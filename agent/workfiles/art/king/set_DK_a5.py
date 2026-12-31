# set_DK_a5.py: DK_a4, and its stone is an eye: iron lids over a red stone, they part when the crown has sunk over his own eyes, and what the stone looks at lies in red light
from parts6_DK_a5 import *
NAME = 'the blind crown, the stone sees'
LINE = 'When the iron crown sinks over his eyes, the red stone in it opens like an eye and sees for him.'
LEVELS = ('A red stone in dull iron glows through a crack, and red sparks fall out of it.', 'The iron parts: the stone looks out, the grass burns red where it looks, and his shadow trails a long limp hand.', 'A great stone between iron horns opens wide, its light sweeps over the grass and embers rise in it.')
FLOATS = True
PLAIN = again('DK_a4')
SPIKES = {1: '''
.kk..........kk.
kybk........kuwk
kbnkk......kkuwk
kbknbk....knkkuk
knkknk....knkkuk
kkkkkk....kkkkuk''', 2: '''
..kk........kk..
.kybk......kuwk.
kybk........kuwk
kybk........kuwk
kbnk........knwk
kbnkk......kkkuk
kbkkkk....kknkuk
knkknk....knkkuk
knkknkk..kknkkuk
kkkknkk..kknkkuk''', 3: '''
.....kk......kk.....
...kkyk......kukk...
..kybkk......kkuwk..
.kybkk........kkuwk.
.kbnk..........knwk.
kybk............kuwk
kbnk............knwk
kbnkk..........kkuwk
.kbnkk........kknuk.
.kbnnkk......kkknuk.
..kbnnkk....kkknuk..
..kknknkk..kknkkuk..
..kkkknkkkkkknkkuk..'''}
HW = {1: (1, 2, 3, 3, 3, 2, 1), 2: (1, 2, 3, 3, 3, 3, 2, 1), 3: (1, 2, 3, 4, 4, 4, 4, 4, 3, 2, 1)}
UP = {'w': 'r', 'r': 'i', 'i': 'e', 'e': 'W', 'u': 'r'}
SINK = {1: ((8, 0), (11, 3), (14, 3), (17, 0)), 2: ((6, 0), (9, 3), (15, 3), (18, 0)), 3: ((3, 0), (6, 3), (18, 3), (21, 0))}
OPEN = {1: ((9, 0), (11, .3), (14, .3), (16, 0)), 2: ((8, .3), (10, .85), (14, .85), (16, .3)), 3: ((3, .5), (6, .15), (7, .15), (9, 1), (16, 1), (18, .15), (21, .5))}
LOOK = {2: ((9, -.4), (11, -.4), (14, .5), (17, 0), (23, 0)), 3: ((7, 0), (9, -1), (10, -1), (15, 1), (17, 1), (19, 0))}
def state(lv, t, walk):                               # how far the crown hangs, how wide the lids are, where the stone looks -1..1, how bright 0..2
    if walk: return 0, {1: .2, 2: .6, 3: .85}[lv], math.sin(TAU * t / N) * .45, 1
    o = key(t, OPEN[lv]); return round(key(t, SINK[lv])), o, key(t, LOOK[lv]) if lv > 1 else 0, 2 if o > .8 or lv == 1 and o > .2 else 1 if o > .4 or lv == 1 else 0
def stone(lv, o, look, heat, back):
    px = {}; H_ = HW[lv]; n = len(H_)
    for i, h in enumerate(H_):
        for x in range(-h, h):
            a = x + .5; r = abs(a) / h; top = i < n * .45
            if not back and abs(a) <= max(.6 if lv == 1 and 1 < i < n - 1 else 0, o * h + .1) and 0 < i < n - 1:
                c = 'i' if a < -h * .55 and i < n * .7 or a < -h * .2 and i < n * .35 else 'r' if a < h * .45 else 'w'
                if heat == 2 and (c == 'w' and i < n * .7 or c == 'i' and i < n * .5): c = UP[c]
                if o > .7 and lv > 1:
                    s = a - look * (h - 1.6)
                    if abs(s) < .55 + (lv == 3 and n * .3 < i < n * .65) * .3 and 1 < i < n - 2: c = 'k'
                    elif abs(s) < 1.6 and heat == 2: c = 'e' if s < 0 or i < n * .4 else 'i'
                if heat == 0 and (i > n * .6 or lv == 1): c = 'w' if c == 'r' else c
            elif a < 0: c = 'y' if x == -h and top else 'b' if x == -h or top and x == 1 - h else 'n'
            else: c = 'u' if x == h - 1 and top else 'w' if x == h - 1 else 'n'
            px[x, i] = c
            if back and x in (-1, 0) and 1 < i < n - 1: px[x, i] = ('wk', 'rw', 'er')[heat][x + 1] if lv > 1 or heat else 'k'
    return px
FAR = '''
...kk...
..kwwk..
..knkwk.
....knwk
....knwk
...kknwk
...knnk.
..knnk..
..knnk..
.knnk...'''
def crown(lv, t, walk, d):
    dn, o, look, heat = state(lv, t, walk); g = SPIKES[lv].split(); px = rows(-10 if lv == 3 else -8, -len(g), SPIKES[lv]); px.update(rows(-8, 0, BAND)); H_ = HW[lv]
    if lv == 1: px = swap(px, 'ybsu', 'bnow')         # at 1 the iron is still dull
    if d == 'up': px.update({p: 'n' for p, c in px.items() if c in 'ir' and p[1] == 1})
    if d == 'right': look = .4 + look * .6
    s = move(stone(lv, o, look, heat, d == 'up'), {1: 2, 2: 2, 3: 1}[lv] if d == 'right' else 0, -len(H_))
    if d == 'right' and lv == 3: px = {p: c for p, c in px.items() if p[0] < 3 or p[1] >= -3}; px.update(rows(4, -12, FAR))     # from the side the far horn is darker and a bit shorter
    spread = heat == 2 and lv == 3
    px.update(inked(s))
    if spread or lv > 1 and heat:                     # the light of the stone on the iron beside it
        for p in list(px):
            if px[p] in 'nub' and p not in s and p[1] < 0 and any((p[0] + a, p[1] + b) in s and s[p[0] + a, p[1] + b] in 'eirW' for a in (-3, -2, 2, 3) for b in (0, 1)): px[p] = 'r' if heat == 2 else 'w'
    if d == 'right': px = {(x, y + round((x + .5) * .1)): c for (x, y), c in px.items()}
    lag = at('walk', d, t - 1).bob if walk else 0
    return move(px, 0, (-18 if lv < 3 else -17) - (d == 'right') * 0 + lag + dn + (d == 'up')), dn, o, look, heat
def body(fr, lv, t, d, walk):
    b = fr.bob; W_ = {1: 6, 2: 9, 3: 11}[lv]; sw = swing(t, walk, (1., 1.8, 2.4)[lv - 1])
    calm = lambda F: tuple((p, q, 'n' if c == 'b' else 'k' if c == 'n' and i > (2 if d != 'right' else 0) else c) for i, (p, q, c) in enumerate(F)) if lv == 1 else F
    if d in ('down', 'up'):
        L = ((-11, -4), (-8, -5 - (lv > 1)), (-4, -5.4 - lv * .8), (1, -W_)); R = ((-11, 3), (-8, 4 + (lv > 1)), (-4, 4.4 + lv * .8), (1, W_ - 1))
        if d == 'down': F = ((0, 0, 'b'), (.12, .1, 'n'), (.3, .26, 'k'), (.4, .36, 'n'), (.47, .44, 'k'), (.66, .66, 'n'), (.74, .74, 'k'), (.93, .94, 'p'))
        else: F = ((0, 0, 'b'), (.1, .08, 'n'), (.2, .2, 'k'), (.32, .3, 'n'), (.4, .4, 'k'), (.52, .5, 'b'), (.56, .54, 'n'), (.62, .62, 'k'), (.76, .78, 'n'), (.82, .85, 'k'), (.93, .94, 'p'))
        w = math.sin(TAU * t / 6) if walk else .4 * math.sin(TAU * t / N)
        hem = {1: tongues(((0, .5, -1, 0), (.5, 1, -1, 0))), 2: tongues(((0, .3, -1.4, .6), (.3, .66, -1, 1 + w), (.66, 1, -1.4, .4 - w))), 3: tongues(((0, .24, -2, 1 - w), (.24, .5, -1.6, 2 + w), (.5, .76, -1.4, 1.4 - w), (.76, 1, -2.4, 1 + w)))}[lv]
        c = cloth(-10, -1 if lv == 1 else 0, L, R, calm(F), hem, sw, b)
    else:
        B = {1: 5, 2: 12, 3: 16}[lv] + walk * (lv - 1); L = ((-10, -4), (-7, -5), (-3, -5.5 - lv), (0, -B)); R = ((-10, 2), (-7, 1), (-3, 1), (0, 1.5))
        F = ((0, 0, 'b'), (.14, .1, 'n'), (.32, .28, 'k'), (.44, .42, 'b' if lv > 1 else 'n'), (.5, .47, 'n'), (.58, .57, 'k'), (.72, .72, 'n'), (.8, .8, 'k'))
        w = math.sin(TAU * t / 6) if walk else .4 * math.sin(TAU * t / N)
        c = cloth(-10, -1 if lv == 1 else 0, L, R, calm(F), tongues(((0, .34, -1.6, .6 + w), (.34, .7, -1, 1 - w), (.7, 1, -1.6, .4))), sw, b)
    return c
PATH = {('down', 0): ((3, -1), (10, 4), (14, 2), (17, 3)), ('down', 1): ((3, -2), (10, 1), (15, 0), (18, -1)), ('up', 0): ((0, 0), (-5, 4), (-11, 9), (-18, 8)), ('up', 1): ((0, 0), (-3, 6), (-9, 7), (-16, 9)), ('right', 0): ((-4, 0), (-10, 1), (-14, 2), (-18, 1)), ('right', 1): ((-4, 0), (-10, 0), (-15, 1), (-19, 0))}
def claw_at(path, u, pic, letters='knp', steep=.6, low=-.6):    # the hand that the train ends in: it grows out of the cloth at u and points where the cloth runs
    x, y = path(u); x0, y0 = path(u - .2); f = x < x0; return claw(x, y, pic, max(low, min(steep, (y - y0) / max(.5, abs(x - x0)))), f, letters)
def train(lv, t, d, walk, light=None):                # here it stays cloth: long folds, one slow bend runs through it, and it ends in the limp hand of DK_a4, that only twitches
    if lv == 1: return PLAIN.ground(at('walk' if walk else 'idle', d, t), 1, t, d)
    k = {2: .72, 3: 1.}[lv]; P = PATH[d, int(walk)]; P = tuple((P[0][0] + (x - P[0][0]) * k, P[0][1] + (y - P[0][1]) * k) for x, y in P)
    o, path = river(P, lambda u: {2: 5., 3: 6.2}[lv] * (1 - {2: .4, 3: .5}[lv] * u), t, 4 if walk else 1, (.9, 1.1)[lv - 2], ((0, 0),), light)
    pic = ('open' if t % 12 < 7 else 'half') if walk else 'half' if (t - 11) % N < 5 else 'open'
    return {**o, **claw_at(path, .97, pic, steep=.4 if walk else .6)}
AIM = dict(down=(90, -56, .62), up=(270, 58, .8), right=(0, 44, .62))    # the middle of what he sees in degrees (90 is towards the player), how far the stone turns to the side, how flat the ground lies
TUFT = (0, 2, 3, 1, 0, 0, 1, 3, 4, 0, 0, 2, 1, 0, 3, 2, 0, 0, 1, 2, 0)      # how high the blades stand over its upper edge, a column each
ROOT = (0, 0, 1, 0, 2, 1, 0, 0, 0, 1, 2, 0, 0, 1, 0)                   # and how far the dark between them bites into the lower one
def beam(lv, t, d, walk, o, look, heat):              # the light on the grass: one joined patch that leaves his feet narrow and widens, its edge a row of blades: (letters, how near a px is to it)
    if lv == 1 or not walk and o < .5 + (lv == 3) * .03: return {}, None
    m, turn, fl = AIM[d]; g = .85 if walk else ease((o - .4) / .5); th = math.radians(m + turn * look); far = {2: 18, 3: 27}[lv] * g; W_ = {2: 6, 3: 8.4}[lv] * (.5 + .5 * g) * (1.2 if d == 'down' else 1)
    ox, oy = 3 if d == 'right' else -.5, 1; c, s_ = math.cos(th), math.sin(th)
    if d == 'down': far *= .6 + .4 * abs(look); W_ *= 1 + .5 * (1 - abs(look))      # straight at us it lies flat and broad on the ground, never a ball
    def in_(x, y):                                    # along the look 0..1, and how far off its middle: 1 is the edge; it ends round
        if d == 'up': return .5, math.hypot((x - look * {2: 4, 3: 7}[lv]) / ({2: 12.5, 3: 16}[lv] * (.6 + .4 * g)), (y - .2) / {2: 2.8, 3: 3.4}[lv])      # ahead of him is behind him on the screen: only a low shine looks out past his hem
        X, Y = x - ox, (y - oy) / fl; u = (X * c + Y * s_) / far; w = W_ * (.3 + .7 * ease(u * 1.5)) * (1 if u < .55 else max(.01, 1 - ((u - .55) / .45) ** 2) ** .5); return u, (Y * c - X * s_) / w
    inside = lambda x, y: 0 < in_(x, y)[0] < 1 and abs(in_(x, y)[1]) < 1
    vx, vy = SPEED[d] if walk else (0, 0); wx, wy = round(vx * t), round(vy * t)
    s = {(x, y) for x in range(-33, 33) for y in range(-14, 21) if inside(x, y) and all(inside(x, y + j) for j in range(1, ROOT[x % 15] + 1)) or any(inside(x, y + j) for j in range(1, TUFT[x % 21] + 1))}
    deep, rest = {}, set(s)
    for i in range(1, 9):
        e = {(x, y) for x, y in rest if any((x + a, y + b) not in rest for a, b in N4)}; deep.update({p: i for p in e}); rest -= e
    core = lambda x, y: abs(in_(x, y)[1]) < .62 and (d == 'up' or .3 < in_(x, y)[0] < .9)
    px = {(x, y): 'r' if n > 1 and any(core(x, y + j) for j in range(TUFT[(x + 7) % 21] // 2 + 1)) else 'w' for (x, y), n in deep.items()}      # hot in the middle, dark towards its rim, blades in that edge too
    for x, y in s:                                    # the blades in it belong to the ground: they stay where they grow while the light goes over them
        X, Y = x + wx, y + wy; j = Y // 4; X -= j % 2 * 2; i = X // 4
        if (X, Y) != (i * 4 + int(noise(i, j) * 2.9), j * 4 + int(noise(j, i + 9) * 2.9)): continue
        lean = 1 if noise(i, j + 3) > .5 else -1; v = abs(in_(x, y)[1]); n = deep[x, y]; pic = 'wuo' if n > 1 and v < .62 and noise(i + 5, j) > .3 else 'www'
        for k, q in enumerate(pic):
            p = x + (k > 1) * lean, y - k
            if deep.get(p, 0) > 1: px[p] = q
    return px, lambda x, y: 1. if 0 < in_(x, y)[0] < 1.1 and abs(in_(x, y)[1]) < 1.5 else 0.
def ground(lv, t, d, walk, o, look, heat):
    g, near = beam(lv, t, d, walk, o, look, heat); tr = train(lv, t, d, walk)
    if near and lv > 1: tr = reddened(tr, near)
    return cut({**g, **tr})
FALL = {1: ((-1, 0, 10, 6, 0), (1, 0, 13, 7, 1)), 2: ((-1, 0, 11, 6, 0), (1, 0, 14, 6, 1)), 3: ()}
def embers(lv, t, d, walk, o, look):
    y = -16 + (d == 'up') ; x = 2 if d == 'right' else 0
    if walk:                                          # he walks away from them: they come off the top of the stone and lie back in the wind of his step
        if lv == 1: return {}
        a, b = SPEED[d]; S = [(x + (-1, 1, 0)[i % 3], y - (9, 14)[lv > 2], i * (12 if lv == 2 else 6) + 1, 8, i) for i in range(2 if lv == 2 else 4)]
        return alive(t, S, EMBER, lambda k, z: (-a * 3.6 * k + (0 if a else (z % 2 * 2 - 1) * 7 * k), -b * 1.6 * k - 5 * math.sin(math.pi * k * .6)))
    g = alive(t, [(x + a, y + b, c, l, z) for a, b, c, l, z in FALL[lv]], SPARK, lambda k, z: ((z * 2 - 1) * (2 + 7 * k), -2 * math.sin(math.pi * min(1, k * 1.6)) + 17 * k * k))
    if lv == 3:
        m, turn, fl = AIM[d]; S = []
        for i, (b, r) in enumerate(((9, 15), (11, 21), (13, 14), (15, 20), (16, 13))):
            if d == 'up': k = key(b, LOOK[3]); S.append(((9 + r * .3) * (1 if k > 0 else -1), -1, b, 7 + i % 2, i)); continue      # they rise out of the shine beside him
            th = math.radians(m + turn * key(b, LOOK[3])); S.append((math.cos(th) * r, math.sin(th) * r * fl - 1, b, 7 + i % 2, i))
        g.update(alive(t, S, EMBER, lambda k, z: (1.6 * math.sin(k * 5 + z), -13 * k ** .8)))
    return g
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    d, walk = fr.dir, fr.act == 'walk'; cr, dn, o, look, heat = crown(lv, t, walk, d)
    neck = {p: 'k' for p in fr.px if fr.head[3] <= p[1] <= -9 + fr.bob and p not in headpx(fr)}
    dx = 0 if walk or lv < 3 else round(look * .8); low = lv == 3 and not walk and t % N in (6, 7, 8, 17)     # the head turns with the stone, the shoulders give under the weight
    c = body(fr, lv, t, d, walk); a = {1: 0, 2: 3, 3: 4}[lv] - (heat < 1)
    if heat and lv > 1: c = reddened(c, lambda x, y: 1. if y < -9 + a - abs(x + .5 - look * 5) * .3 and d != 'up' or d == 'up' and y < -8 + a and x * look > 0 else 0.)
    if low: c = {(x, y + (y < -3)): v for (x, y), v in sorted(c.items(), key=lambda q: -q[0][1])} | {p: v for p, v in c.items() if p[1] > -3}
    man = edged(grown(fr)); q = Look({**inked(man), **inked(c), **move({**neck, **smokehead(fr)}, dx, 0)}, {}, move(cr, dx, 0))
    q.ground = ground(lv, t, d, walk, o, look, heat); q.glow = cut(embers(lv, t, d, walk, o, look)); return seal(q)
