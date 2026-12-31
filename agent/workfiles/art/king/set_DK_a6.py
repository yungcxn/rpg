# set_DK_a6.py: DK_a4, and its train is alive: at 1 it creeps, at 2 it has climbed his back and holds on, at 3 all of it heaves up behind him and its hands lift the sunken crown off his eyes
from parts6_DK_a5 import *
import set_DK_a5 as twin
base = again('DK_a4'); IRON = base.base.CROWN
NAME = 'the blind crown, the train lifts it'
LINE = 'The long train of shadow behind him is alive: when the crown sinks over his eyes it climbs up his back and lifts it off again.'
LEVELS = ('A short train of shadow creeps after him, a hand at its end feels its way over the grass.', 'The train has climbed his back: one hand holds on to his cape and pulls itself up while he is blind, red light runs through it.', 'The whole train rises behind him like a wave, its hands take the crown by the band, lift it off his eyes, hold it and let it down.')
FLOATS = True
TALL = '''
.k......kk......k.
kyk....kirk....kuk
kbyk..kiirrk..kuwk
kbbk..kiirrk..kuwk
.kbk..kbirwk..kwk.
.kbnk.kbrrwk.kuwk.
..kbkkkbkrwkkkuwk.
..kbnkkkbukkkknwk.
.kbnnkkkbukkkknuk.
.kbnkkkkbnkkkknuk.
.knknkkkbnkkknkuk.
.knkknkknnkknkkwk.'''
SINK = {1: ((9, 0), (12, 3), (15, 3), (18, 0)), 2: ((5, 0), (8, 3), (14, 3), (17, 0))}
LIFTED = (0, 0, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 0, -2, -4, -5, -4, -4, -3, -2, -1, 0)      # 3: it sinks, lies there, is taken, goes up in five steps, hangs, comes down 1 px a step
HEAVE = {2: ((3, 7), (8, 12), (14, 12), (19, 7)), 3: ((2, 7), (4, 7), (10, 20), (12, 19), (17, 27), (19, 24), (21, 20), (23, 12.5))}      # how high the train has climbed his back
DRAW = ((2, 1), (4, 1), (10, .5), (20, .5))           # and how much of it still lies out
PATH = {('down', 0): ((3, -1), (12, 7), (18, 0), (25, 1)), ('down', 1): ((3, -2), (12, 3), (17, -1), (22, -4)), ('up', 0): ((0, 0), (-5, 6), (-12, 7), (-22, 11)), ('up', 1): ((0, 0), (-3, 6), (-11, 6), (-20, 11)), ('right', 0): ((-4, 0), (-11, 2), (-17, 0), (-25, 3)), ('right', 1): ((-4, 0), (-12, 0), (-16, 2), (-22, 1))}
def crown(lv, t, walk, d):
    dn = 0 if walk else LIFTED[t % N] if lv == 3 else round(key(t, SINK[lv])); hot = 2 if dn > 1 else 1 if walk and t % 6 < 3 or dn < -1 else 0
    if lv < 3:
        px = rows(-8, 0, IRON[lv]); h = len(IRON[lv].split()) - 4; px = move(px, 0, -h); px = swap(px, 'ybso', 'bnou') if lv == 1 else px
    else: px = rows(-9, -12, TALL); px.update(rows(-8, 0, BAND))
    gem = {p for p, c in px.items() if (c in 'ir' or c == 'w' and abs(p[0]) < 3) and p[1] < 0}
    up = {'w': 'r', 'r': 'i', 'i': 'e'}; dim = {'r': 'w', 'i': 'r'}
    px.update({p: (up if hot == 2 else dim if hot == 0 and p[0] >= 0 else {}).get(px[p], px[p]) for p in gem})
    if d == 'up': px.update({p: 'n' for p, c in px.items() if c in 'ir' and p[1] == 1})
    if hot == 2: px.update({p: {'n': 'w', 'u': 'r'}.get(c, c) for p, c in px.items() if p not in gem and p[1] < 1 and any((p[0] + a, p[1] + b) in gem for a in (-3, -2, 2, 3) for b in (0, -1))})
    if d == 'right': px = {(x, y + round((x + .5) * .1)): c for (x, y), c in px.items()}
    return move(px, 0, (-18 if lv < 3 else -17) + (at('walk', d, t - 1).bob if walk else 0) + dn + (d == 'up')), dn, hot
def run(lv, t, walk):                                 # the red that runs down the train: where it is, how hot
    if lv == 1: return None
    k = (t % 12) / 11 if walk else (t % N - (6 if lv == 3 else 8)) / 9
    return (.12 + .85 * k, 1.1 - .5 * k) if 0 <= k <= 1 else None
def feel(t):                                          # a hand that feels its way: out slowly, open, a pause, it shuts and draws back: (how far 0..1, picture)
    t %= 12; return (0., .2, .5, .8, 1., 1., 1., .9, .6, .3, .1, 0.)[t], ('half', 'open', 'open', 'open', 'open', 'open', 'half', 'clutch', 'clutch', 'clutch', 'half', 'half')[t]
def drag(t):                                          # walking it holds on to the grass and is pulled long, lets go, catches up
    t %= 12; return (0., .15, .3, .5, .7, .85, 1., 1., .6, .3, .1, 0.)[t], ('open', 'half', 'clutch', 'clutch', 'clutch', 'clutch', 'clutch', 'half', 'open', 'open', 'open', 'open')[t]
def lying(lv, t, d, walk):                            # the train on the grass, and the hands that belong to it
    dr = key(t, DRAW) if lv == 3 and not walk else 1; f, pic = (drag if walk else feel)(t + (6 if lv == 3 else 0)); k = {1: .3 + .16 * f, 2: .6 + .1 * f, 3: .72 + .08 * f}[lv]
    P = PATH[d, int(walk)]; P = tuple((P[0][0] + (x - P[0][0]) * k, P[0][1] + (y - P[0][1]) * k) for x, y in P)
    o, path = river(P, lambda u: {1: 4. * (1 - .3 * u), 2: 4.8 * (1 - .35 * u), 3: (6.4 - walk * {'right': 1.2, 'down': 0, 'up': -.6}[d]) * (1 - .45 * u)}[lv], t, 4 if walk else 1, (.8, 1.4, 1.3)[lv - 1] * dr * dr, {1: ((0, 0),), 2: ((0, 0),), 3: ((0, 0),)}[lv], run(lv, t, walk), (.8, 1.4, 1.5 if walk else 2.2)[lv - 1] * dr * dr, dr)
    if lv == 3 and dr < .8: pic = 'clutch'            # it holds on to the ground while the rest of the train climbs
    o.update(twin.claw_at(path, .97, pic, steep=.4 if walk else .6, low=.1 if dr < .8 else -.25 if walk else 0))
    return o, path
SIDE = """
.......kkkk..
..kkkkkybnkk.
.kbbbbbnnkkkk
kbnnkkkkkkkkk
knkkkkkybnkkk
kkkbbbbnnkkkk
.kbnnkkkkkkkk
.knkkkkybnkkp
.kk.kbbnnkkkp
...kbnkkkkkp.
...kkkkkkkp.."""                                      # a hand that takes hold from the right: three bent fingers with ink between them, hooked at their ends
BELOW = """
....kk......
.kkkbnk.....
kbnkbnkkkk..
kbnkbnkkbnk.
kbnkbnkkbnk.
kbnkbnkbnkk.
kynkynkbnk..
kknkknkynkk.
.kkkkkkknkkp
.kkkkkkkkkkp
..kkkkkkkkp.
...kkkkkkp.."""                                       # and one that takes hold from below
SHAPE = {'down': (((0, 1), (.05, -4), (.14, -9), (.3, -11), (1, -9)), ((0, 7), (.05, 10), (.14, 12), (.3, 12.4), (.6, 13), (.85, 15), (1, 18)), 3),
    'up': (((0, -4), (.05, -6), (.2, -8), (.5, -9), (.75, -11), (.9, -14), (1, -19)), ((0, 3), (.05, 5), (.2, 7), (.5, 8), (.8, 9), (1, 7)), 5),
    'right': (((0, -9), (.05, -11), (.18, -13), (.45, -12.6), (.7, -13.5), (.88, -17), (1, -22)), ((0, -3), (.05, 0), (.2, 1), (1, 2)), 3)}      # its two edges from the crest down to the grass, the row it stands on
def heave(lv, t, d, walk):                            # the train climbs him from behind: one dark mass with long folds, waves run up it, violet on the far edge, the red of the crown inside
    H = 7 if walk and lv > 1 else key(t, HEAVE[lv]) if lv > 1 else 0
    if H < 3: return {}, H
    L, R, y1 = SHAPE[d]; y0 = round(y1 - 3 - H); n = y1 - y0; o = {}; s = math.sin(TAU * t / (6 if walk else 12)); red = None if walk else (y1 - (t - (7 if lv == 3 else 6)) * 3.2)
    z = max(0., 1 - (H - 7) / 11)                     # low it is only a hump that hides behind him and slopes down into the train; the higher it climbs the broader it stands
    if d == 'down': L = tuple((k, x + 6 * z) for k, x in L); R = tuple((k, x - z * (1.5 + 1.5 * (.1 < k < .5) + 5 * (k > .6))) for k, x in R)
    if d == 'right': L = tuple((k, x + z * (1 + 1.5 * (.1 < k < .6) + 5 * (k > .6))) for k, x in L)
    if d == 'up': L = tuple((k, x + z * 5 * (k > .8)) for k, x in L)
    for y in range(y0, y1 + 1):
        k = (y - y0) / n; q = min(k, (y - y0) / 26 + (k > .5) * (k - .5) * 2 * (1 - n / 28)); step = round(t * (1.5 if walk else 1.125)); b = 1 if (y + step) % 9 in (3, 4, 5) else 0; a, e = curve(L, q), curve(R, q)
        a, e = round(a + s * .5 * (1 - k)) - b * (d != 'down'), round(e + s * .5 * (1 - k)) + b * (d != 'right')
        for x in range(a, e + 1):
            u = (x - a + .5) / (e - a + 1); f = u + .1 * math.sin(y * .28 + t * TAU / 24)
            ro = (y + step + round(9 * (u - .42) ** 2)) % 9; c = 'n' if .2 < f < .3 or .42 < f < .47 or .6 < f < .7 or .82 < f < .87 else 'k'
            if ro == 3 and .14 < u < .36 and d != 'down': c = 'b'
            if ro == 4 and .1 < u < .42 and d != 'down': c = 'n'
            if d == 'down' and u > .72: c = 'n' if ro == 4 else 'k'
            if x == a or u < .12 and d != 'down': c = 'b' if x == a and (y + step) % 9 != 7 else 'n'
            if x == e: c = 'p'
            if red is not None and 0 <= y - red < 9 and abs(f - (.78 if d == 'down' else .3 if d == 'right' else .52)) < .075 * (1 - (y - red) / 11): c = 'i' if y - red < 2 else 'r' if y - red < 5 else 'w'
            if y <= y1 + 1.4 * math.sin(x * .7 + 1) - 7 * (u - .5) ** 2 - .4: o[x, y] = c
    return inked(o), H
GRIP = {'down': ((SIDE, 0, 1, -21, (4, 9)), (BELOW, 0, -15, -18, (-1, 9))), 'up': ((BELOW, 0, 0, -18, (1, 9)), (SIDE, 1, -2, -20, (-3, 9))), 'right': ((SIDE, 1, -1, -21, (-4, 9)),)}      # picture, mirrored, where it lies on the crown, where it comes from
HOLD = {2: {'down': (SIDE, 0, 0, -8), 'up': (BELOW, 0, -8, -8), 'right': (SIDE, 1, 0, -7)}, 3: {'down': (SIDE, 0, -1, -10), 'up': (BELOW, 0, -8, -10), 'right': (SIDE, 1, 0, -9)}}
def grips(lv, t, d, walk, dn, H):                     # the short hands: one holds on to his cape and pulls itself up while he is blind; at 3 it goes on up and a second one comes, both take the crown by its band and lift (from the side he hides the second): (on him, on the crown)
    lay = lambda pic, m, x, y: {(x + (-i if m else i), y + j): c for (i, j), c in rows(0, 0, pic).items()}; over, on = {}, {}
    if lv == 1: return on, over
    if lv == 2 or walk:
        pic, m, x, y = HOLD[lv][d]; return lay(pic, m, x, y - round((H - 7) * .8) + (at('walk', d, t - 1).bob if walk else 0)), over
    pic, m, x, y, (a, b) = GRIP[d][0]; hx, hy = HOLD[3][d][2:]; g = key(t, ((4, 0), (10, 1), (21, 1), (26, 0)))
    q = lay(pic, m, round(lerp(hx, x, g)) + round((2 if d == 'down' else -2) * math.sin(math.pi * g)), round(lerp(hy, y + dn, g))); (over if g > .45 else on).update(q)
    pic, m, x, y, (a, b) = GRIP[d][-1]; g = key(t, ((8, 0), (12, 1), (20, 1), (24.6, 0)))
    if g > .15 and d != 'right': over.update(lay(pic, m, x + round(a * (1 - g)), y + dn + round(b * (1 - g))))
    return on, over
def smoke(lv, t, d, walk, path):
    S = [(*path(u), b, l, z) for u, b, l, z in {1: ((.6, 3, 11, 0), (.95, 15, 10, 1)), 2: ((.4, 2, 11, 0), (.7, 10, 11, 1), (.95, 17, 11, 2)), 3: ((.3, 0, 11, 0), (.8, 4, 12, 1), (.5, 9, 11, 2), (1., 13, 12, 1), (.65, 18, 11, 3))}[lv]]; a, b = SPEED[d] if walk else (0, 0)
    return alive(t, [(x - 2, y - 3, s, l, z) for x, y, s, l, z in S], WISP, lambda k, z: (1.6 * math.sin(k * 5 + z) - a * 2 * k, -11 * k ** .8 * (.6 if walk else 1) - b * 1.2 * k))
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    d, walk = fr.dir, fr.act == 'walk'; cr, dn, hot = crown(lv, t, walk, d)
    neck = {p: 'k' for p in fr.px if fr.head[3] <= p[1] <= -9 + fr.bob and p not in headpx(fr)}
    c = twin.body(fr, lv, t, d, walk)
    if hot and lv > 1: c = reddened(c, lambda x, y: y < -10 + (2 if hot < 2 else 4) - abs(x + .5) * .2)
    if lv == 3 and not walk and t % N in (5, 6, 7): c = {(x, y + (y < -3)): v for (x, y), v in sorted(c.items(), key=lambda q: -q[0][1])} | {p: v for p, v in c.items() if p[1] > -3}
    m, H = heave(lv, t, d, walk); on, over = grips(lv, t, d, walk, dn, H); g, path = lying(lv, t, d, walk); up = d == 'up'
    low = {p: v for p, v in m.items() if p[1] > (1 if up else -1)}; m = {p: v for p, v in m.items() if p not in low}      # what of it lies on the grass is ground
    him_ = {**inked(edged(grown(fr))), **inked(c), **neck}; near = grow(grow({p: 1 for p in {**on, **over}}) | set(on) | set(over)) | grow({**on, **over})      # round a hand that lies on him his cloth is plain black, so the hand is read
    if up: him_ = {**him_, **smokehead(fr), **{p: v for p, v in m.items()}}
    him_ = {p: 'k' if p in near else v for p, v in him_.items()}; m = {p: 'k' if p in near else v for p, v in m.items()}
    q = Look({**him_, **({} if up else smokehead(fr)), **on}, {} if up else m, {**cr, **over})
    q.ground = cut({**g, **low}); q.glow = cut({p: v for p, v in smoke(lv, t, d, walk, path).items() if p not in q.body and p not in q.front}); return seal(q)
