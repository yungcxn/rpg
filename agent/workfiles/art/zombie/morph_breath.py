# morph_breath.py: change b of the page zombie-morph, His Last Breath: it leaves him, stands before him in his own shape, looks at him and goes into the ring; what is
# left does not breathe. back: it comes out of the ring and steps into him, one great gasp
from morph_kit import *
from morph_wound import grown, rusted, vars_
MOUTH = (7, -13); RINGHAND = (2, -3)
MIST = dict(k='b', w='b', n='b', u='y', r='W', o='W', s='W', e='W')
def ghost(px, t, k=1.0, seeds=(MOUTH,), thin=0.0):   # himself in breath: his own face and coat in three cold tones; below the knee it is only a torn, drifting tail
    d = far(px, seeds); top = max(d.values()); out = {}
    for (x, y), v in px.items():
        if d[x, y] + 3 * soft(x, y, 7) > k * (top + 5): continue
        down = (y + 8) / 10; n = soft(x + t * .3, y * .7 + t * .6, 4)
        if down > 0 and n < down * 1.05 or n < thin: continue
        X = x + (round(1.6 * math.sin(y * .6 + t * .45) * max(0, down)) if down > 0 else 0); out[X, y] = 'W' if d[x, y] + 5 > k * (top + 5) and k < 1 else MIST.get(v, v)
    return out
def glint(sc, x, y, up, r):
    px = {(0, 0): 'W'}
    for i in range(1, r + 1): t = 'W' if i < r * .6 else 's' if i < r else 'y'; px.update({(i, 0): t, (-i, 0): t, (0, i): t, (0, -i): t})
    sc.over(Cell(px, True), x, y - up)
class Air:                                           # wisps that go from a place to a place, each its own bow
    def __init__(s, c, me): s.c, s.me, s.W = c, me, []; c.each.append(s.draw)
    def send(s, a, b, n, long=9, r=2.0, seed=None): s.W.append([a, b, s.c.t, long, r, random.random() * 6 if seed is None else seed])
    def draw(s, sc, t):
        for a, b, t0, long, r, sd in s.W:
            k = (t - t0) / long
            if not 0 <= k <= 1: continue
            px = {}
            for i in range(9):
                q = k - i * .045
                if q < 0: continue
                e = EASE['both'](q); x, y = lerp(a[0], b[0], e) + 3 * math.sin(q * 4 + sd) * math.sin(q * math.pi), lerp(a[1], b[1], e) + 4 * math.sin(q * math.pi) * math.sin(sd); w = r * (1 - i / 9)
                for u in range(-2, 3):
                    for v in range(-2, 3):
                        if math.hypot(u, v) <= w * .8: px.setdefault((round(x) + u, round(y) + v), 'W' if i < 4 else 'y')
            sc.put(Cell(px, True), s.me.x, s.me.y + 2, shadow=False, z=3)
        s.W = [w for w in s.W if t - w[2] <= w[3]]
SLACK = P(sink=3, lean=.26, head=(1, 2), tilt=28, near=(3, 0), far=(4, -1), feet=((-2, 0), (3, 0)))
def into(c, me):
    air = Air(c, me); G = dict(px=None, dx=0, up=0, z=1); m = man(); star = [0]
    c.each.append(lambda sc, t: G['px'] and sc.put(Cell(G['px'], True), me.x + G['dx'], me.y + 1, lift=G['up'], shadow=False, z=G['z'])); me.on.append(lambda me_, sc: star[0] and glint(sc, me.x + RINGHAND[0], me.y, -RINGHAND[1], star[0]))
    heard(c, 'draws')
    for i in range(5): me.pic = squash(Cell(m), 1, 1 + .1 * EASE['out']((i + 1) / 5)).px; i < 4 and [air.send((20 + 3 * q, -22 + 9 * q), MOUTH, 1, 6, 1.6, q * 2) for q in range(3)]; yield      # he draws it in once more
    tall = squash(Cell(m), 1, 1.1).px; slack = me.zom(P(**{**vars_(SLACK), 'hide': ('bush',)})); mid = me.zom(P(sink=1.5, lean=.12, head=(0, 1), tilt=12, hide=('bush',))); beat = (0, 1, 6, 7, 13)
    heard(c, 'last!')
    for i in range(14):                              # and out it goes, and goes on going out. his heart: three times, each later
        k = (i + 1) / 14; q = EASE['both'](k); body = blend(man() if i > 1 else tall, mid, q, [MOUTH], edge='y'); me.pic = moved(body, 0, -1) if i in beat else body; i in (0, 6, 13) and setattr(c, 'jolt', 1)
        G['px'] = ghost(m, c.t, min(1, k * 1.25), seeds=((-7, -11),)); G['dx'] = 13 + 9 * EASE['out'](k); G['up'] = 2 + 5 * k
        if i < 11: air.send(MOUTH, (G['dx'] - 4, -13 - G['up']), 1, 5, 2.4 - i * .1)
        yield
    heard(c, 'slack'); me.fetters()
    for i in range(5): k = EASE['into']((i + 1) / 5); me.pic = grown(me, P(sink=1.5, lean=.12, head=(0, 1), tilt=12).mix(SLACK, k), 0); G['px'] = ghost(m if i < 2 else Cell(m).flip().px, c.t); G['dx'] = 22; G['up'] = 7; yield      # it turns round to him
    c.dust(me.x - 5, me.y, 4, -1)
    for i in range(6): G['px'] = ghost(Cell(m).flip().px, c.t); G['up'] = 7 + round(math.sin(i)); me.pic = grown(me, SLACK, 0); yield      # they look at one another
    heard(c, 'ring'); f = Cell(m).flip().px; hand = (RINGHAND[0] - G['dx'], RINGHAND[1] + G['up'])
    for i in range(7):                               # and the ring draws it in, feet first
        k = (i + 1) / 7; out = {}; g = ghost(f, c.t, thin=.2 * k)
        for (x, y), v in g.items():
            r = math.dist((x, y), hand); q = max(0, min(1, k * 2.1 - r / 34)); q = q * q; X, Y = lerp(x, hand[0], q), lerp(y, hand[1], q) - 5 * math.sin(q * math.pi)
            if q < .97: out[round(X), round(Y)] = v
        G['px'] = out; star[0] = (0, 1, 2, 3, 5, 7, 5)[i]; me.pic = grown(me, SLACK, 0); yield
    G['px'] = None
    for i in range(8): star[0] = (3, 2, 1, 0, 0, 0, 0, 0)[i]; me.pic = grown(me, SLACK, 0); yield      # nothing
    up = P(sink=2, lean=.1, head=(0, 0), tilt=-8, near=(1, -1), far=(3, -2), feet=((-2, 0), (3, 0)))
    heard(c, 'head')
    for i in range(2): me.pic = grown(me, SLACK.mix(up, (i + 1) / 2), .2 * i); yield
    for i in range(4): me.pic = grown(me, up, .3 + .24 * i); yield
    me.level > 1 and c.burst('WWey', me.x - 4, me.y, 20, 3 * me.level, 1.1, lift=.8, g=.03, shape='flake', sway=.4, rest=22, life=40)
    heard(c, 'rise')
    for i in range(6): me.pic = me.zom(up.mix(me.rest, EASE['both']((i + 1) / 6))); yield
    me.on.clear()
def back(c, me):
    air = Air(c, me); G = dict(px=None, dx=0, up=0); m = man(); star = [0]; me.calm = False; lift_ = P(sink=0, lean=-.05, head=(0, 0), tilt=8, near=(8, -9), far=(3, -3), feet=((-2, 0), (3, 0)))
    c.each.append(lambda sc, t: G['px'] and sc.put(Cell(G['px'], True), me.x + G['dx'], me.y - 2, lift=G['up'], shadow=False, z=-1)); me.on.append(lambda me_, sc: star[0] and glint(sc, me.x + 9, me.y, 10, star[0]))
    heard(c, 'holds')
    for i in range(4): me.pic = grown(me, me.rest.mix(lift_, EASE['out']((i + 1) / 4)), 1 - .3 * i); star[0] = (0, 2, 4, 7)[i]; yield      # he holds it up to his eyes
    heard(c, 'out')
    for i in range(7):                               # it comes out, goes round him and stands behind him
        k = (i + 1) / 7; me.pic = grown(me, lift_, 0); star[0] = (5, 4, 3, 2, 1, 0, 0)[i]; i < 5 and [air.send((8, -10), (-13 + 3 * j, -14 + 6 * j), 1, 6, 2.2, 1.5) for j in (0, 1)]; G['px'] = ghost(m, c.t, k * 1.1, seeds=((8, -12),)); G['dx'] = -17; G['up'] = 5; yield
    heard(c, 'gasp!')
    for i in range(3): G['dx'] = (-12, -6, -2)[i]; G['up'] = (4, 2, 1)[i]; G['px'] = ghost(m, c.t); me.pic = grown(me, lift_, 0); yield
    G['px'] = None; me.on.clear(); rusted(c, me, 14); a = me.zom(P(**{**vars_(lift_), 'hide': ('bush',)})); arch = bend(Cell(squash(Cell(m), 1, 1.12).px), -.16).px; c.jolt = 3; c.stop = 1
    for i in range(6):                               # the gasp: he is thrown upright by it, and is warm from the chest out
        me.lift = (2, 4, 4, 3, 1, 0)[i]; me.pic = blend(a, arch, min(1, (i + 1.6) / 5), [(-3, -8)], edge='W'); [air.send((8 + 16 * math.cos(q + i), -13 + 13 * math.sin(q + i)), MOUTH, 1, 5, 1.8) for q in (-1.1, 0, 1.1)] if i < 4 else 0; yield
    c.thud(me.x, me.y, .4)
    for i in range(12):                              # and coughs: grave dust, then breath
        me.pic = man('lift', 0) if i < 4 or 7 <= i < 9 else man(); i in (1, 7) and (heard(c, 'cough' if i == 1 else 'lives'), c.burst('yybn' if i == 1 else 'WWy', me.x + 9, me.y + 1, 11, 7 if i == 1 else 4, 1.5, 0, 50, lift=.4, g=.05, drag=.9, life=16), c.puff(me.x + 13, me.y + 1, 11, 3.4, 'yybn' if i == 1 else 'WWyy', 14, vx=.5, vu=.15)); yield
SCENES = dict(breath=lambda level: morph(level, into, back)); LEVELS = {}
