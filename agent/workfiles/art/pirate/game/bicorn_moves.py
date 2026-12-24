# bicorn_moves.py: the swivel gun's body moves. right (and the leap up and down, the turn) is the picked strip itself: bicorn.py's own
# scripts are played without a picture, KEEP says from where to where; down and up else are drawn here, a body for each of the side's
# frames: sink, feet, hat and the gun's pitch are the side's own (seen_from), MORE says what it cannot tell, raised() is the stamp
# cloth, gun, smears, shots are code; Worn, Along, Prone and Held say by own(level, f) what px game.py's Pose and Front cannot draw
import copy, functools
import bicorn
from game import *
LEVEL = 2; HAT = 'bicorn'                             # the level whose poses all three share
OWN = {(1, n) for n in ('shove', 'ready', 'stamp')}   # but these: facing right level 1 has poses of its own in the strips
class Worn(Pose):                                     # his coat as the gun's strips have it: red to the calf, its back straight down
    def own(s, level, f): me = gunner(level); me.p = s; me.pl = -s.plait; me.lift = s.up; px = dict(cell(f, level, HAT, s).px); f == 'right' and me.coat(px, s); return px
class Prone(Front):                                   # flat on the gun, up or down the field: the cell holds the gun itself, its mark is None
    def own(s, level, f):
        me = gunner(level); me.axis, me.prone, me.flame, me.c.t = f, 1, 0, s.t
        return me.flat(Pose(head=(0, -s.late))).px
class Along(Worn):                                    # the gun beside him, up or down the field: the strip's own cell without it, his fist whole on top
    def own(s, level, f):
        me = gunner(level); me.axis, me.gunpx, me.c.t = f, lambda *a: {}, s.t; return me.along(seen(f, copy.copy(s))).px
class Held(Front):                                    # a Front with the gun: what hide names of his arms lies behind him in its red sleeve; out of breath he keeps his plaits
    hide = ()
    def own(s, level, f):
        q = copy.copy(s); q.arms = tuple('gone' if i in s.hide else a for i, a in enumerate(s.arms)); body_ = dict(front(f, level, HAT, q).px); out_ = {}
        for i in s.hide: lay(out_, move(flung(level, (-1, 1)[i], s.arms[i], s.sink), round(s.x), 0))
        if s.bow and f == 'up':
            dy = round(s.head[1] + s.sink) - 1
            for p, d in zip(plaits(level, f), s.plait): lay(body_, {k: c for k, c in move(swing(p, d), round(s.head[0] + s.x), dy).items() if -10 + s.sink < k[1] < -1})
            lay(body_, move(flung(level, 1, s.arms[1], s.sink), round(s.x), 0))     # bent over he still has the gun by its grip
        a = s.arms[1]; at = (math.floor(a[1] + s.x + .5), math.floor(a[2] + s.sink + .5)); lost = f == 'up' and a[1] > 8 and sum(body_.get((at[0] + i, at[1] + j)) in ('o', 'u') for i in (-1, 0, 1) for j in (-1, 0, 1)) < 2
        if (q.fly or lost) and 1 not in s.hide:       # the flying coat, or level 3's wide one, never covers the fist on the gun
            lay(body_, {k: c for k, c in move(flung(level, 1, a, s.sink), round(s.x), 0).items() if abs(k[0] - a[1] - s.x) < 4 and abs(k[1] - a[2] - s.sink) < 4})
        return {**out_, **body_}
def gunner(level): c, me, _ = bicorn.stage_(level, (), 88, 74); return me
@functools.lru_cache(maxsize=None)
def film(name, level=LEVEL):                          # a script of the strip played out: the pose, the gun's angle, his height and way on every frame
    import random; random.seed(7); me = gunner(level); c = me.c; c.scripts = []; out_ = []; B = bicorn; dive = lambda x, y: B.leap(c, me, x, y)
    def loaded(k): me.load = k; me.set = None; me.ang = 0; me.p = B.LOW; me.calm = False
    def stamp(): me.p = B.P(sink=4, lean=.16, near=(8, -5), feet=((10, 0), (-8, 0))); me.ang = 6; yield from B.stamp(c, me, level); yield from B.lay_down(me, 4); yield from B.shoot(c, me); yield from me.settle(5)
    def shot(k, *a): loaded(k); yield from B.shoot(c, me, *a); yield from me.settle(6)
    def hold(): yield from B.mount(c, me); yield from B.fill(c, me, level); yield from B.burst(c, me)
    def struck(): yield from me.play(bicorn.Key(B.P(sink=3, lean=-.3, near=(4, -9), feet=((6, -1), (-7, 0)), hat=(0, -2), plait=4), 5, -24, -10))
    script = dict(shove=lambda: B.shove(c, me), spin=lambda: B.spin(c, me), stamp=stamp, ball=lambda: shot(1), brace=lambda: shot(1, True), leap=lambda: dive(1, 0), leap_down=lambda: dive(0, 1), leap_up=lambda: dive(0, -1), hold=hold, struck=struck)[name]
    x0, y0 = me.x, me.y
    for _ in script(): me.tick(); c.t += 1; out_.append((copy.copy(me.live()), me.set[1] if me.set else me.ang, me.lift, me.x - x0, me.y - y0, me.whirl, me.rear, me.axis, me.prone, c.t)); c.scripts, c.bits, c.pieces = [], [], []
    return out_
KEEP = dict(                                          # move: script, its first frame there, the first one no longer his, the hits {frame: name}
    shove=('shove', 0, 13, {8: 'shove'}), stamp=('stamp', 0, 20, {12: 'stamp'}), lay=('stamp', 20, 24, {}),
    fire=('stamp', 24, 30, {24: 'shot'}), kick=('stamp', 30, 51, {30: 'shot'}), settle=('stamp', 51, 56, {}), brace=('brace', 0, 13, {0: 'shot'}),
    ready=('leap', 0, 4, {}), swing=('leap', 4, 13, {}), leap=('leap', 13, 23, {13: 'shot', 14: 'butt', 15: 'butt'}), skid=('leap', 23, 28, {}), bring=('leap', 28, 34, {}),
    mount=('hold', 4, 13, {}), burst=('hold', 38, 61, {38: 'burst'}))
TURNED = (-40, -19, 9, 41)                            # the turn: his body at these angles from the middle of a facing; the table in bicorn.txt lays them in a row
def cut(name, level):                                 # every frame of the strip facing right
    src, first, end, hits = KEEP[name]; q = film(src, level if (level, name) in OWN else LEVEL); out_ = []
    for a in range(first, end): p, ang, up, *_, rear = q[a][:7]; w = Worn(**vars(p)); w.up = up; out_.append(Frame(w, 2, ang, behind=rear or 48 < abs(ang) < 132, hit=hits.get(a, '')))
    return out_
Worn.up = 0
def on(p, ang, grip=8): a = math.radians(ang); p.far = (p.near[0] + math.cos(a) * grip - math.sin(a) * 2, p.near[1] + math.sin(a) * grip + math.cos(a) * 2); return p       # as Gunner.live: the other hand on the barrel
def side(p, ang, ticks): w = Worn(**{**vars(p), 'guns': None}); return Frame(on(w, ang), ticks, ang, behind=48 < abs(ang) < 132)
def pitch(f, a):                                      # the side's angle (down is more) seen from the front or behind: which way it lies on the screen, how long it looks
    v = math.sin(math.radians(30 + a if f == 'down' else 30 - a)); ahead = 90 if f == 'down' else -90; return (ahead if v > -.15 else -ahead), max(28, min(100, round(abs(v) * 100)))
def F(f, hand, off, ticks=2, ang=None, long=100, behind=None, hit='', hide=None, **k):     # hand (x, y) of the sword arm on the gun, off the other (x, y, elbow x, y); up: mirrored, the gun beyond him, the other arm behind him
    u = f == 'up'; el = lambda h, sd: (*h[:2], *(h[2:] or (sd * 12, min(-5, h[1] / 2 - 3)))); a, b = (el(hand, -1), el(off, 1)) if not u else (el(off, -1), el(hand, 1)); k.setdefault('dive', not u)
    q = Held(arms=(('to', *a), ('to', *b)), **k); q.hide = hide if hide is not None else (0,) if u else (); return Frame(q, ticks, (-90 if u else 90) if ang is None else ang, behind=u if behind is None else behind, hit=hit, long=long)
FLIP = 26                                             # a gun going from down to up the screen, or back: on the frame between it points at the eye, its handles stand upright over the barrel, on neither side
CARRY = dict(down=((0, -4), (6, -1)), up=((10, -7), (-4, -9, -12, -6)))
def laid(f, q, ticks, side_ang=-2, dy=0, name=''):             # base.py's own move with the gun in both hands, before his chest as the strip carries it
    (a, b), (c, d, *el) = CARRY[f]; dy += 0 if f == 'up' else max(0, min(q.head[1] * .9, 5 - q.sink)); ang, long = pitch(f, side_ang); a, long = (12, 62) if q.bow and f == 'up' else (a, long); k = {n: v for n, v in vars(q).items() if n not in ('arms', 'hat', 'dive')}; k.update(dict(sink=2, head=(0, 2 + q.sink)) if q.bow and name == 'tired' else {}); return F(f, (a, b + dy), (c, d + dy, *el), ticks, ang, long, hat=(q.hat[0], max(-1, q.hat[1])), **k)
SQUARE = ((-1, 0, ''), (1, 0, ''))
def base_move(name, f):
    n, _, pose = ACTS[name]; T = dict(idle=8, walk=5, run=3, dash=3, land=4, hurt=4, tired=10)[name]; out_ = []
    for i in range(n):
        q = pose(f, i)
        if f != 'right': out_.append(laid(f, Front(sink=BREATH[i], legs=SQUARE, hat=(0, BREATH[i] - LATE[i])) if name == 'idle' else q, T, dict(land=(-6, 5, 6, 3, 0, -2), hurt=(-24, -20, 4, 4, 0), tired=(5,) * 4).get(name, (-2,) * 8)[i], -1 if name == 'hurt' and i < 2 else 0, name)); continue
        rest, ang = bicorn.REST[LEVEL]
        if name == 'idle': q = copy.copy(rest); q.i = i
        elif name in ('walk', 'run'): q.near = (rest.near[0] - (i % 4 == 0), rest.near[1] + min(1, round(q.sink))); q.plait *= .5
        elif name == 'dash': q.near = ((8, -5), (10, -5), (11, -5), (11, -5), (10, -4))[i]
        elif name == 'land': q.near = ((8, -6), (9, -5), (9, -5), (9, -5), (10, -4), (10, -4))[i]; ang = (-6, 5, 6, 3, 0, -2)[i]
        elif name == 'hurt': q.near = (4, -9) if i < 2 else (8, -5); ang = (-24, -20, 4, 4, 0)[i]; q = copy.copy(film('struck')[2 * i][0]) if i < 2 else q
        elif name == 'tired': q.near = (9, -3); ang = 5
        out_.append(side(q, ang, T))
    return out_
def turn(f):                                          # the strip's own drawing: his hands go round with the gun
    out_ = []; mid = dict(right=0, down=90, up=270)[f]
    for i, d in enumerate(TURNED):
        a = math.radians(mid + d); x, y = round(math.cos(a) * 6), round(-6 + math.sin(a) * 6 * .42); p = Worn(sink=2 + (i > 1), near=(x, y), far=((x * .8 + 2) if f == 'right' else x * .9 + 2, y + 1), feet=((6, -(i < 2)), (-6, -(i > 1))), plait=5, lean=-.12, tail=6)
        if f == 'up': p.near, p.far = [(-1 - h[0], h[1]) for h in (p.near, p.far)]          # game.py mirrors them back
        out_.append(Frame(p, 2, math.degrees(math.atan2(math.sin(a) * .42, math.cos(a))), behind=math.sin(a) < -.15, hit='turn', long=100 if f == 'right' else max(84 if f == 'up' and i in (1, 2) else 50, round(100 * math.hypot(math.cos(a), math.sin(a) * .42)))))
    return out_
def field(name, f):                                   # the leap up or down as picked: turned about, flat on the gun, down on his knees, the gun before him again
    Q = film('leap_' + f); q = [(i, v) for i, v in enumerate(Q) if v[7]]; fly = [i for i, v in q if v[8]]; a, u, out_ = fly[0], f == 'up', []; s = 1 if u else -1
    if name == 'leap' or name == 'skid':              # ten frames in the air as on the side, the last flat one is the first of the skid
        for n, i in enumerate(fly):
            p = Prone(arms=(('to', -6, -20 if u else -5, -12, -14), ('to', 6, -20 if u else -5, 12, -14))); p.t = Q[i][9]; p.late = int(i > a + 5)
            if (n < 10) == (name == 'leap'): out_.append(Frame(p, 2, None, behind=True, hit='' if name == 'skid' else 'butt' if n else 'shot'))
    if name == 'leap': return out_
    def film_(i, ang, long, sway=0): p = Q[i][0]; w = Along(**{**vars(p), 'hat': (0, max(-2, p.hat[1]))}); w.t = Q[i][9]; w.plait += sway; w.near, w.far = [(-1 - h[0], h[1]) if h and u else h for h in (p.near, p.far)]; out_.append(Frame(w, 2, ang, behind=not u and ang < 0, long=long))
    if name == 'skid': [film_(i, 90 * s, 62, (3, -2, 1, 0)[i - fly[-1] - 1]) for i, v in q if fly[-1] < i < fly[-1] + 5]; return out_
    on_ = lambda *k: [out_.append(F(f, h, o, 2, g, l, sink=sink, legs=SQUARE, head=(0, hd), tail=(t, t), plait=(-p, p))) for h, o, g, l, sink, hd, t, p in k]
    if name == 'swing':                               # the first three frames only where he faced this way already: from the side the turn's bodies stand there
        on_(*(((-6, -5), (0, -2), 90, 46, 4, 1, 1, 0), ((-8, -7), (0, -5, 7, -4), 90, FLIP, 3, 0, 2, 1), ((-10, -9), (-4, -7, 6, -4), -90, 38, 2, 0, 2, 1)) if not u else (((10, -8), (-4, -9, -12, -6), -90, 46, 4, 1, 1, 0), ((10, -9), (-4, -10, -12, -7), -90, 60, 3, 0, 2, 1), ((10, -10), (-4, -10, -12, -8), -90, 74, 2, 0, 2, 1)))
        [film_(i, g, l) for i, (g, l) in zip([i for i, v in q if i < a], ((-90, 80), (-90, 84), (-90, 84), (-90, 80), (-90, 62), (-90, 62)) if not u else ((-90, 84), (-90, 84), (-90, 44), (90, FLIP), (90, 50), (90, 62)))]
    else:                                             # and the last two of this
        [film_(i, g, l) for i, (g, l) in zip([i for i, v in q if i > fly[-1] and i > fly[-1] + 4], ((-90, 80), (-90, 84), (-90, 46), (90, FLIP)) if not u else ((90, FLIP), (-90, 46), (-90, 84), (-90, 80)))]
        on_(*(((-6, -7), (1, -5, 7, -4), 90, 34, 2, 0, 2, -1), ((-2, -5), (4, -2), 90, 42, 2, 0, 1, 0)) if not u else (((10, -9), (-4, -10, -12, -7), -90, 70, 2, 0, 2, -1), ((10, -8), (-4, -9, -12, -6), -90, 60, 2, 0, 1, 0)))
    return out_
def at_(keys_, i):                                    # a value on its way from key to key: ((frame, value), ..)
    for (a, v), (b, w) in zip(keys_, keys_[1:]):
        if i <= b: return v + (w - v) * max(0, i - a) / (b - a)
    return keys_[-1][1]
# what the side does not tell of a move: how far his coat stands off and its hem flies, the head's nod beyond the lean, the gun longer or shorter by, all by the frame of the strip
MORE = dict(
    shove=dict(tail=((0, 1), (2, 2), (5, 2), (6, 7), (7, 9), (8, 8), (9, 6), (11, 3), (12, 2)), lift=((0, 0), (5, 1), (6, 5), (7, 7), (8, 6), (9, 3), (11, 1), (12, 0)), long=((0, 0), (5, -8), (6, 4), (7, 18), (8, 22), (10, 14), (12, 8)), aside=((0, .2), (5, .8), (6, 1), (10, 1), (12, .5)), hand=((0, 0), (5, 0), (6, 1), (7, 3), (8, 3), (12, 2))),
    fire=dict(tail=((0, 3), (1, 5), (2, 4), (5, 1)), lift=((0, 1), (1, 3), (2, 2), (5, 0)), up=dict(long=((0, 14), (1, 32), (2, 20), (3, 8), (4, 0)), tail=((0, 4), (1, 9), (2, 8), (3, 5), (5, 1)), lift=((0, 2), (1, 7), (2, 5), (3, 2), (4, 0)), hand=((0, -1), (1, -4), (2, -2), (4, 0)), nod=((0, 0), (1, -2), (2, -1), (3, 0)))),
    brace=dict(tail=((0, 3), (1, 6), (3, 6), (6, 4), (12, 1)), lift=((0, 1), (1, 3), (4, 3), (7, 1), (12, 0)), nod=((0, 1), (12, 1))),
    kick=dict(tail=((0, 1), (2, 3), (3, 6), (5, 9), (8, 9), (10, 7), (13, 5), (16, 3), (20, 1)), lift=((0, 0), (2, 1), (3, 5), (5, 8), (8, 9), (10, 6), (13, 3), (16, 1), (20, 0))),
    settle=dict(tail=((0, 1), (4, 1)), lift=((0, 0), (4, 0))), ready=dict(tail=((0, 1), (1, 3), (3, 1)), lift=((0, 0), (1, 2), (3, 0)), aside=((0, .4), (2, 1))),
    mount=dict(tail=((0, 2), (2, 5), (5, 4), (6, 6), (7, 5)), lift=((0, 1), (3, 2), (5, 3), (6, 6), (7, 3))),
    burst=dict(tail=((0, 5), (2, 7), (5, 6), (8, 4), (11, 3), (13, 6), (15, 9), (16, 9), (17, 7), (19, 4), (21, 2)), lift=((0, 2), (3, 1), (9, 2), (12, 4), (14, 7), (16, 9), (17, 5), (19, 1), (21, 0)), aside=((11, 0), (16, .8), (17, 1), (21, 1), (22, .6)), nod=((14, 0), (15, .5), (16, 1), (17, -2), (18, -1), (19, 0))))
def legs_of(p, f):                                    # the side's feet from the front or behind: the one ahead lower on the screen or higher, the one behind far or its sole at us
    u = f == 'up'; out_ = []
    for i, (x, y) in enumerate(p.feet):
        s = 1 if (i == 0) == u else -1; far = x < -5; dx = s * min(3, 1 + abs(x) / 5); lifted = y < -.9
        if lifted: out_.append((s * 4, 3 + round(y * .35), 'sole' if u else 'knee'))
        elif u: out_.append((dx, 0 if not far else 1, 'sole' if far and p.lean > .2 else ''))
        else: out_.append((dx, 1 if x > 9 else 0 if not far else -1 if p.lean > .2 else 0, 'far' if far and p.lean > .2 else ''))
    return tuple(out_ if not u else out_[::-1])
def seen_from(f, v, i, more, hit=''):  # one frame of the strip facing us or away: sink, hat, feet, the gun's pitch are the side's own
    p, a = v[0], v[1]; u = f == 'up'; more = {**more, **more.get('up', {})} if u else more; k = lambda n: at_(more[n], i) if n in more else 0; ang, long = pitch(f, a); long = max(28, min(100, round(long + k('long')))); ahead = (p.near[0] - 10) * .25 + p.lean * 13 + k('hand')
    n, l = k('tail'), k('lift'); swing_ = max(-4, min(4, p.plait * .4)); hat_ = (0, max(-1, round(p.hat[1]))); nod = round(p.lean * (6 if u else 9) + k('nod')); y0 = low(-5, p.sink)
    if u:
        hand = (12 if long < 40 else 10 + (n > 4), min(-5, max(-14, -7 - ahead * .8 + (p.near[1] + 4) * .3))); off_ = (-4, hand[1] - 2, -12, min(-5, hand[1] + 1))
    else: hand = (-6 * k('aside'), min(1 - p.sink, max(-7.5 + long * .07 + max(0, nod), -4 + ahead * .8 + (p.near[1] + 4) * .3))); off_ = (6 + hand[0], hand[1] + 1 + 5 * long / 100)
    q = F(f, hand, off_, 2, ang, long, hit=hit, sink=p.sink, legs=legs_of(p, f), head=(0 if u else 3 * k('aside'), max(-1, min(4, nod))), hat=hat_, tail=(n, n), plait=(-swing_, swing_), open=max(0, (p.sink - 2) / 2), wave=i * 2, short=not u and n > 7)
    if u: q.pose.fly = l if n >= 6 else 0; q.pose.lift = max(0, min(l, -y0 - 3))
    else: q.pose.lift = l
    return q
def drawn_anew(name, f):                              # down | up of a move whose strip shows the side only, frame for frame
    u = f == 'up'; src, first, end, hits = KEEP[name]; Q = film(src)[first:end]; hit = lambda i: hits.get(first + i, '')
    if name in ('stamp', 'lay'): return raised(name, f, Q, hit)
    out_ = [seen_from(f, v, i, MORE[name], hit(i)) for i, v in enumerate(Q)]
    if name == 'mount' or name == 'burst':            # the gun hangs under him: his hands on its butt before his lap, from behind both hidden
        for i, (k, v) in enumerate(zip(out_, Q)):
            a = v[1]
            if name == 'mount' or i == 0:
                y = v[0].near[1] * .7 - 2; k.ang, k.long = (90, 98) if i > 2 or name == 'burst' else (90, (88, 97, 98)[i]) if not u else ((-90, 28), (90, 46), (90, 74))[i]; k.behind = True; slide = u and name == 'mount' and i < 3; q = F(f, (-1, y) if not u else (0, y, 13, y / 2 - 3), (5, y) if not u else (-4, y, -13, y / 2 - 3), hide=(0, 1) if u else ()); k.pose.arms, k.pose.hide, k.pose.dive = q.pose.arms, q.pose.hide, 1
                if slide: k.pose.arms, k.pose.hide = (('to', -4, y, -13, y / 2 - 3), ('to', (11, 9, 5)[i], (-7, -8, -7)[i], 14, -9)), (0,)      # from his hip in under him, the sword hand on it all the way
            elif u and i < 3: k.ang, k.long = 90, (0, 72, 46)[i]; k.pose.arms, k.pose.hide = (('to', -4, -8, -12, -6), ('to', (0, 6, 9)[i], (0, -7, -9)[i], 14, -9)), (0,)     # out from under him to his hip, the sword hand on it
            elif not u: k.long = min(98, k.long)
    return out_
def raised(name, f, Q, hit):                          # the breech into the turf: the gun goes up at his sword side, so hat and face stay clear
    u = f == 'up'; leg = 'sole' if u else 'knee'; m = -1 if u else 1; W = ((-3, 0, ''), (3, 1 - u, '')); J = lambda y: ((-1, y, leg), (1, y - 1, leg))
    # frame, sword hand, other hand, angle, length, then the body
    K = (((0, ((-3, -6), (4, -4)), ((10, -7), (-4, -9, -12, -6)), 28 if not u else 76, dict(sink=3, head=(0, 1))), (1, ((-8, -10), (-1, -8, 7, -4)), ((11, -9), (-4, -10, -12, -7)), FLIP if not u else 84, dict(sink=4, head=(0, 2))), (2, ((-11, -14), (-6, -10, 5, -4)), ((12, -12), (-2, -11, -12, -7)), 40 if not u else 92, dict(sink=4, head=(0, 2))),
        (3, ((-13, -13), (13, -7, 13, -9)), ((13, -12), (11, -17)), 74 if not u else 100, dict(sink=1.6, legs=J(-1), tail=(3, 3), lift=2, plait=(-1, 1))), (4, ((-14, -16), (15, -11, 14, -8)), ((14, -15), (13, -21)), 100, dict(sink=0, legs=J(-2), hat=(0, -1), tail=(5, 5), lift=2, plait=(-1, 1))), (7, ((-14, -18), (15, -15, 14, -9)), ((14, -17), (13, -23)), 100, dict(sink=-1, legs=J(-3), hat=(0, -1), tail=(3, 3), lift=1)), (9, ((-14, -17), (15, -13, 14, -8)), ((14, -17), (13, -23)), 100, dict(sink=-1, legs=J(-2), hat=(0, -1), tail=(4, 4), lift=2, plait=(1, -1))),
        (10, ((-14, -15), (15, -16, 14, -10)), ((14, -14), (13, -19)), 100, dict(sink=1 if u else 2, legs=J(-2), hat=(0, -1), tail=(7, 7), lift=6, open=1, plait=(-2, 2))), (11, ((-13, -13), (15, -15, 14, -9)), ((14, -11), (12, -16)), 100, dict(sink=6 if u else 4, legs=W, head=(0, 2 if u else 1), hat=(0, -2 if u else -1), tail=(6, 6), lift=5, open=2, plait=(-3, 3))), (12, ((-13, -14), (12, -9, 14, -8)), ((14, -11), (12, -16)), 100, dict(sink=5 if u else 6, legs=W, head=(0, 2), hat=(0, -1 if u else -2), tail=(5, 5), lift=2, open=3, plait=(1, -1))), (14, ((-13, -14), (10, -6, 13, -8)), ((14, -11), (12, -16)), 100, dict(sink=5, legs=W, head=(0, 2), hat=(0, 0), tail=(3, 3), lift=1, open=2, plait=(2, -2))), (19, ((-13, -14), (9, -7, 13, -8)), ((14, -11), (12, -16)), 100, dict(sink=5, legs=W, head=(0, 2), tail=(1, 1), open=1))) if name == 'stamp' else
        ((-1, ((-13, -14), (9, -7, 13, -8)), ((14, -11), (12, -16)), 100, dict(sink=5, legs=W, head=(0, 2), tail=(1, 1), open=1)), (0, ((-11, -13), (2, -7, 9, -3)), ((13, -11), (10, -15)), 46 if not u else 100, dict(sink=5, legs=W, head=(0, 2), tail=(2, 2), open=1)), (1, ((-8, -11), (-2, -8, 7, -4)), ((12, -11), (-2, -11, -12, -7)), FLIP if not u else 92, dict(sink=4.5, legs=W, head=(0, 1), tail=(3, 3), lift=1, open=1)), (2, ((-3, -8), (4, -5)), ((11, -10), (-4, -10, -12, -7)), 32 if not u else 70, dict(sink=4, legs=W, head=(0, 1), tail=(2, 2), open=1)), (3, ((0, -6), (6, -3)), ((10, -9), (-4, -10, -12, -7)), 47 if not u else 53, dict(sink=4, legs=W, head=(0, 2), tail=(1, 1), open=1))))
    out_ = []
    for i in range(len(Q)):
        b = next(k for k in K if k[0] >= i); a = max((k for k in K if k[0] <= i), key=lambda k: k[0]); t = (i - a[0]) / max(1, b[0] - a[0]); pose = lambda k: Front(**{**dict(legs=W), **k[4]}, arms=tuple(('to', *(h if len(h) == 4 else (*h, s_ * 13, min(-6, (h[1] - 9) / 2)))) for h, s_ in zip((k[1] if not u else k[2]), (-1, 1) if not u else (1, -1)))); q = between(pose(a), pose(b), t)
        long = round(a[3] + (b[3] - a[3]) * t); up_ = u or (name == 'stamp' and i > 1) or (name == 'lay' and i < 1); stand = -98 if not u else -82; ang = 90 if not up_ else stand if long == 100 else -90; hide = u and len((a if t < .5 else b)[2][1]) == 4
        fr = F(f, q.arms[0][1:], q.arms[1][1:], 2, ang, long, hit=hit(i), hide=(0,) if hide else (), dive=0, behind=u or ang == stand or name == 'stamp' and i == 3, **{n: v for n, v in vars(q).items() if n in ('sink', 'head', 'hat', 'legs', 'tail', 'lift', 'open', 'plait')}); fr.pose.wave = 2 * i; y0 = low(-5, q.sink); fr.pose.lift = max(0, min(q.lift, -y0 - 3)) if u else q.lift; out_.append(fr)
    return out_
LOWK = dict(legs=((-3, 0, ''), (3, 1, '')), head=(0, 2), open=1)
def aim(f):                                           # light held: dug in, he trembles with the match
    if f == 'right': return [Frame(on(Worn(sink=s, lean=.1, near=(7, -5), feet=((11, 0), (-10, 0))), 0), 4, 0) for s in (4.6, 4)]
    g = pitch(f, 0); return [F(f, *((0, -6), (6, -3)) if f == 'down' else ((10, -9), (-4, -10, -12, -7)), 4, *g, sink=s, **LOWK) for s in (5, 4)]
def ride(f):                                          # on the gun: two that shake, one whose hat jumps as a band lights
    if f == 'right': return [Frame(Worn(sink=5 + (i == 1), lean=.14, near=(6, -1), far=(8, -2), feet=((6, 1), (-5, 1)), hat=(0, (0, -1, -3)[i]), plait=(1, -1, 2)[i]), 4, 90, behind=True) for i in range(3)]
    u = f == 'up'; leg = 'sole' if u else 'knee'; return [F(f, (-1, -6) if not u else (0, -6, 13, -7), (5, -6) if not u else (-4, -6, -13, -7), 4, 90, 98, behind=True, hide=(0, 1) if u else (), sink=5 + (i == 1), legs=((-4, 1, leg), (4, 1, leg)), head=(0, 2), hat=(0, (0, 0, -1)[i]), tail=(2 + i, 2 + i), open=3, plait=((0, 1, -1)[i],) * 2) for i in range(3)]
def low_kick(f):                                      # level 1's own: the ball only shoves him, his boots hardly leave the grass
    q = film('ball', 1)
    if f == 'right': return [Frame(Worn(**vars(q[i][0])), t, q[i][1]) for i, t in ((3, 2), (5, 6))]
    return [seen_from(f, q[i], i, dict(tail=((3, 4), (6, 6)), lift=((3, 2), (6, 4)))) for i in (3, 4, 5, 6)]
def heel(f): return [Frame(Worn(sink=3 + i, near=(-3, -7), far=(6, -6), feet=((0, 0), (0, 0))), 2, 0, behind=True) for i in (0, 1)] if f == 'down' else []       # a leap back the way he came: his face to the eye half way, the gun stays where it lies
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'hurt', 'tired', 'shove', 'turn', 'stamp', 'lay', 'aim', 'fire', 'brace', 'kick', 'low_kick', 'settle', 'ready', 'swing', 'heel', 'leap', 'skid', 'bring', 'mount', 'ride', 'burst')
@functools.lru_cache(maxsize=None)
def built(f, level):
    out_ = {}; had = {}
    for n in NAMES:
        fr = base_move(n, f) if n in ACTS else dict(turn=turn, aim=aim, ride=ride, low_kick=low_kick, heel=heel)[n](f) if n in ('turn', 'aim', 'ride', 'low_kick', 'heel') else cut(n, level) if f == 'right' else field(n, f) if n in ('swing', 'leap', 'skid', 'bring') else drawn_anew(n, f); done = []
        for k in fr:                                  # only bodies alike px for px are one, and equal frames in a row
            k.pose = had.setdefault((frozenset(body_cell(f, LEVEL, HAT, k.pose).items()), hands(f, LEVEL, k.pose)[0]), k.pose)
            if done and done[-1].pose is k.pose and done[-1].long == k.long and (k.ang is None or round(done[-1].ang) == round(k.ang)) and not k.hit: done[-1].ticks += k.ticks
            else: done.append(k)
        out_[n] = done
    return out_
def moves(name, f, level): return [copy.copy(k) for k in built(f, 1 if f == 'right' and level == 1 else LEVEL)[name]]
RIM = {1: (4.3, 'Wyb'), 2: (5.2, 'Wso'), 3: (6.2, 'WWy')}
def held(level):
    r, tone = RIM[level]; L = bicorn.LONG[level]
    def end(at, y, h, color):                         # a round end of it, h high: what color(d, x, y) says d of the way out
        px = {(at[0] + x, round(y) + j): c for x in range(-7, 8) for j in range(-7, 8) for d in [math.hypot(x / r, j / h)] if d < 1.02 for c in [color(d, x, j)]}; return ink(px)
    lit = lambda x, y: tone[0 if x + y < -2 else 1 if x + y < 4 else 2]
    def mouth(d, x, y): return ('W' if level == 3 and (x + 7) % 3 == 0 else 'r' if level == 3 and y > 0 else 'k') if d < .62 else 'k' if level == 3 and d < .74 and (x + 7) % 3 else lit(x, y)
    BUTT = {1: 'ybn', 2: 'sou', 3: 'ybn'}[level]
    def butt(d, x, y): return BUTT[0 if x + y < -2 else 1] if d < .4 else 'k' if d < .62 else BUTT[0 if x + y < -3 else 1 if x + y < 3 else 2]
    def fn(at, ang, long=100):
        q = long / 100
        if long == FLIP:                              # at the eye: the barrel is only its mouth, what stands on its back stands up behind that
            g = {p: c for p, c in bicorn.gun_px(level, 90, at, q).items() if abs(p[0] - at[0]) < 6}; y = round(at[1] + L * q)
            if level == 2: lay(g, ink({(at[0] + i, y - 6 - j): 'y' if i < 0 else 'b' for j, w in ((0, 1), (1, 1), (2, 2), (3, 2), (4, 1)) for i in range(-w, w)}))
            if level == 3: lay(g, ink({(at[0] + s_ * (5 + j // 2) - (s_ < 0), y - 3 - j): 'W' if s_ < 0 else 'y' for s_ in (-1, 1) for j in range(6)}))
            lay(g, end(at, y, r, mouth)); return g
        g = bicorn.gun_px(level, ang, at, q)
        if long == 100: return {p: c for p, c in g.items() if p[1] <= 2}
        if long < 40 and ang < -45: lay(g, end(at, at[1] + 4, r * min(1, (.42 - q) * 10), butt))      # away from the eye: its round butt under his fist
        if long <= 44 and ang >= 45: lay(g, end(at, at[1] + L * q, r * min(1, .3 + (.44 - q) * 6), mouth))      # near the eye's line its mouth is seen: a round rim, black inside
        return g
    return fn
def off(level): return None
