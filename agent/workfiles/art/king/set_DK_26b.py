# set_DK_26b.py: he wears who he was: the cape is the skin of the boy, its arms knotted at his throat, its face empty; at 3 air goes into it and it screams
from parts5_DK_26b import *
NAME = 'he wears who he was'
LINE = 'His cape is the skin of the boy he was. It was not given freely.'
LEVELS = ('The empty arms are knotted at his throat, the hands hang down his chest and drip. Blood runs from under the iron crown.',
          'The empty face hangs at his shoulder with holes for eyes and a mouth. Where he walks, blood is smeared over the grass.',
          'The whole skin drags behind him and its fingers claw two red tracks into the ground. Air goes into it, the head rises beside his and screams, he pulls the knot tight and it falls in.')
CROWN = {1: '''
....u.........
....uk.....u..
u...ukk...uk..
uk..ukk..uk...
.uk.ukk.u.uk..
.uk.ukk.uk.uk.
.ukkukkkukkuk.
uuuuuuuwwwwwwk
wwwwwwwwwwwkkk
kukkkukkkukkwk''', 2: '''
....u.........
....uk........
....ukk.....u.
u...ukk....uk.
uuk.ukk...ukk.
.uk.ukk.u.uk..
.ukkukk.uk.uk.
.ukkukkkukkuk.
uuuuuuuwwwwwwk
wwwwwwwwwwwkkk
kukkkukkkukkwk''', 3: '''
.....u..........
.....uk.........
u....ukk.....uuu
uuk..ukk....uk.k
.ukk.ukk.u..uk..
..uk.ukk.uk.ukk.
.ukk.ukk.uk..uk.
.ukkkukkkukkkuk.
uuuuuuuuuwwwwwwk
wwwwwwwwwwwwwkkk
kukkkukkkkukkkwk
.kkkkkkkkkkkkkk.'''}
def dark(fr, px):                                     # his skin, hair and coat without a trace of blue: skin w, all else black; the face open, its shade only under the hair
    return {p: 'w' if fr.part.get(p) == 'face' and c in 'kn' and p[1] > -14 - (fr.dir == 'right') and p not in eyes(fr) else 'k' if c == 'n' else c for p, c in px.items()}
BLOOD = {'down': {1: ((-3, -26, 10, 1), (3, -23, 9, 1), (-6, -20, 6, 0), (1, -19, 4, 0)), 2: ((-3, -27, 12, 1), (4, -23, 10, 1), (-6, -21, 9, 1), (0, -19, 4, 0)), 3: ((-3, -28, 14, 1), (4, -24, 13, 1), (-6, -23, 11, 1), (1, -20, 6, 1), (-1, -18, 3, 0))}}
BLOOD['up'] = {l: tuple((x, y, n - 1, w) for x, y, n, w in v) for l, v in BLOOD['down'].items()}
BLOOD['right'] = {1: ((-4, -26, 10, 1), (2, -23, 9, 1), (-7, -20, 6, 0), (0, -19, 4, 0)), 2: ((-4, -27, 12, 1), (3, -23, 10, 1), (-7, -21, 8, 1), (-1, -19, 5, 0)), 3: ((-3, -28, 13, 1), (4, -24, 9, 1), (-6, -23, 12, 1), (1, -20, 7, 1))}
def boy(mouth=3, up=0):                       # the empty face from the front: scalp, holes that hang down at the corners, a mouth hole mouth rows long; up: filled with air
    top = '..kk.kkkk... .kwukwuwwk.. kwuwwuwwuwk. kwwuwwwwwwk.' if up else '..kkkkkk.... .kwuwwwwkk.. kwuwwuwwuwk. kwwwwwuwwwk.'
    face = 'kwuooouuuwk. kuouuouuuwk. kuukkuukkuwk kukkkuukkkwk kukkkuukkkwk kukkuuuukkwk .kuuouuuuwr.'
    m = ['.kwukkkuuwr.'] + ['.kwkkkkkuwr.'] * max(0, mouth - 2) + ['.kwukkkkuwr.'] if mouth < 6 else ['.kwuwkwkuwr.', '.kwkkkkkkwr.'] + ['.kwkkkkkkwr.'] * (mouth - 5) + ['..kwkkkkwr..'] * 2 + ['..kwkwkwwr..']
    end = '...kwuuwr... ...rrwrr.... ....r..r....'
    return rows(-6, 0, f'{top} {face} {" ".join(m)} {end}'), 14 + len(m)
def air(fr, t, lv):                                   # how full it is 0..1, how long the mouth stands open, does he pull
    if fr.act == 'walk': return (.45, (3, 3, 4, 4, 3, 3)[t % 6], 0) if lv == 3 else (0, 3, 0)
    if lv < 3: return 0, seq(t, (0, 3), (9, 4), (12, 5), (18, 4), (20, 3)) if lv == 2 else 3, 0
    return (seq(t, (0, 0), (8, .2), (10, .45), (12, .7), (14, 1), (18, .5), (19, 0)), seq(t, (0, 3), (11, 4), (14, 8), (15, 10), (18, 4), (19, 2), (22, 3)), 17 <= t <= 20)
def skin(P, tongues, t, seed=0, nu=44, nv=44, wet=.9, pat='wuowuuwwuuuwwuww'):   # hide pulled between edges: folds that run down, a wet red hem
    def tone(u, v, x, y):
        e = 1 - .1 * abs(math.sin(math.pi * tongues * u + seed)) ** .6 * 1.6
        if v > e: return ''
        if v > e - .09: return 'w' if hashed(seed, x) > .6 else 'r'
        if v > e - .16 and hashed(seed, x, 1) > .45: return 'r'
        return pick(pat, u)
    return patch(P, tone, nu, nv)
KNOT = ('''
..uu........uw..
.uouu......uuww.
.wuouu....uuuww.
..wwuuurruuuww..
.....wurruw.....
.....wurrww.....
....wu.rr.wu....
...wu..r...wu...
...wu.......wu..
..ooo......ooo..
..ooou....oooou.
.o.o.u....o.o.u.
.o.o.u....o.o.u.
...u........o...''', '''
.uuu........uuw.
uoouu......uuuww
wuoouu.rr.uuuuww
.wwuuurrruuuuww.
....wuurrruw....
....wwrrrrww....
....wu.rr..wu...
...wu..rr...wu..
...wu..r....wu..
..ooo......oooo.
..ooou.....ooouu
.o.o.u.....o.o.u
.o.o.u.....o.o.u
...u.........o..''')
def knot(fr, t, lv, pull=0):
    if fr.dir == 'right':
        s = (0, 0, -1, -1, 0, 0)[t % 6] if fr.act == 'walk' else 0; q = rows(-4, -12, '''
.uuuu...
uuouuuu.
wwuuuurr
..wuurrr
....uwrw
....ouwr
....ouw.
...ouuw.
...o.uw.
...k.ok.'''); return {(x + (s if y > -6 else 0), y + fr.bob): c for (x, y), c in q.items()}
    px = rows(-8, -12, KNOT[lv > 1]); s = (1, 1, 0, -1, -1, 0)[t % 6] if fr.act == 'walk' else 0
    if pull: px = {(x + (1 if x < -1 and y > -6 else -1 if x > 1 and y > -6 else 0), y - (y > -7)): c for (x, y), c in px.items()}
    return {(x + (s if y > -5 else 0), y + fr.bob): c for (x, y), c in px.items()}
CLAW = {(0, 0): '...uw... ..uuww.. .kwuwwk. k..k.k.k k..k..kk .k.k..k.', (1, 0): '...uw... .uuww... .kwuwkk. k.k.k..k k.k..k.k k..k..k.',
    (0, 1): '..kkwwu. .k..wuuw k..kkwww ..k..kw. ....k... ...k....', (1, 1): '.kkkwu.. k...wuuw .kkkkww. k....w.. ...kk...'}
def claw(k=0, side=0): return rows(-4, 0, CLAW[k, side])       # the fingers are bare dark lines on the grass: thin, bent, each its own way
def sleeve(pts):                                      # an empty arm: flat, two px, a sharp crease where it is bent
    o = {}
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1); tall = abs(y1 - y0) >= abs(x1 - x0)
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            if tall: o[x, y] = 'u'; o[x + 1, y] = 'w'
            else: o[x, y] = 'u'; o[x, y + 1] = 'w'
    for x, y in pts[1:-1]: o[x, y] = 'o'; o[x + 1, y + 1] = 'k'
    return o
def dress(fr, level, t):
    lv, d, walk, b = level, fr.dir, fr.act == 'walk', fr.bob
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    full, mouth, pull = air(fr, t, lv); W_ = (lambda p=0.: wave(t, 4, -p)) if walk else (lambda p=0.: 0.)
    m = man5(fr, '26'); hd = dark(fr, head5(fr, '26')); m = {p: {'r': 'k'}.get(c, c) if p not in hd else c for p, c in dark(fr, m).items()}
    cr = crownof(CROWN[lv], fr, t, x0=-8 if d == 'right' or lv == 3 else -7, over='')
    br = move(bleed(move(cr, 0, -b), move(hd, 0, -b), [(x, y, n + (i > 0 and (t + 5 * i) % 12 >= 8), w) for i, (x, y, n, w) in enumerate(BLOOD[d][lv])]), 0, b); low_ = max(y for _, y in cr) - (3 if lv == 3 else 2); br = {p: c for p, c in br.items() if not (low_ <= p[1] <= low_ + 1 and p in cr)}     # the band stays whole, the blood runs over and under it
    ground, glow = {}, {}
    if d == 'down':
        w = (8, 10, 11)[lv - 1]; y1 = (0, 2, 3)[lv - 1]
        P = lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .6 + .9 * W_(.3 * v) * v, lerp(-11 + b * (1 - v), y1 - 2 * (1 - abs(2 * u - 1)), v))
        ls = [skin(P, 3, t)]; fx, fy = 11, -13
        if lv == 3:
            fx, fy = -12, -15; j = round(W_(.2))
            ls = [sleeve(((-8, -9), (-13, -4), (-12, 0), (-14, 3 + j))), sleeve(((7, -9), (10, -6), (10, -1), (15, 3 - j)))] + ls
            ground |= smear(fr, t, ((-17, 2, -9, 10, 1, 1.05), (17, 2, -9, 9, 2.6, 1.05)))
        body = stack(*ls); body.update(rim(m))
        if lv > 1:
            f, h = boy(mouth, full > .3); f = {(x + round(.2 * (y - 6) * (1 - full) * (1 if lv == 2 else -1)), y): c for (x, y), c in f.items()}
            body.update(rim(move(f, fx, fy - round(9 * full if lv == 3 else 0) + round(.8 * W_(.25)) + b)))
        if lv == 2: ground |= smear(fr, t, ((-8, 2, 0, 27, 3, .95), (-4, 1, 0, 18, 5, .8), (1, 3, 0, 24, 4, .9), (6, 1, 0, 20, 7, .8)))
        body.update(rim(knot(fr, t, lv, pull)))
        if pull: body.update(rim(move(rows(-5, -9, 'ww.kww wkrrwk .krrk.'), 0, b)))
        a, g_ = drips(t, ((-1, -4, 3, 2), (-5, 0, 4, 13)) if lv == 1 else ((-1, -2, 4, 2), (5, 1, 5, 12), (-7, -20, 4, 17)))
    elif d == 'up':
        w = (9, 10, 12)[lv - 1]; y1 = (3, 5, 7)[lv - 1]
        P = lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .6 + .9 * W_(.3 * v) * v, lerp(-12 + b * (1 - v), y1 - 2.4 * abs(2 * u - 1) ** 2, v))
        ls = [rim(m), skin(P, 3, t, pat='uouuwwuuwwwwuwwuuwww')]
        if lv == 3:
            j = round(W_(.2)); ls += [sleeve(((-8, -9), (-12, -3), (-11, 2), (-14, 7 + j))), sleeve(((7, -9), (10, -4), (12, 3), (10, 9 - j)))]
            ground |= smear(fr, t, ((-14, 2, 9, 24, 1, 1.05), (11, 2, 11, 26, 2, 1.05)))
        body = stack(*ls)
        if lv == 1: body.update({p: c for p, c in move(rows(-4, -10, 'uuowk.wuw .uuwrk.ww ...wrkw.. ...krkw.. ..wrrkw.. ..krrkw.. ..wrkkw.. ...wrkw.. ...krkw.. ....rk... ....rk...'), 0, b).items()})
        if lv == 1 and not walk and 10 <= t < 17:     # the cut down its back gapes for a moment
            n = 2 if 12 <= t < 15 else 1; body.update({(x, y): 'k' if abs(x + .5) < n else 'r' for y in range(-8 + (n < 2), -2 - (n < 2)) for x in range(-1 - n, 1 + n)})
        if lv > 1:
            f, h = boy(mouth, full > .3); body.update(rim(move(f, 0, -11 - round((4 if lv == 3 else 0) * full) + b + round(.6 * W_(.25)))))
        if lv == 2: ground |= smear(fr, t, ((-7, 2, 2, 24, 3, .95), (-3, 1, 2, 16, 5, .8), (1, 3, 2, 20, 4, .9), (6, 1, 2, 17, 7, .8)))
        body.update(rim(move(rows(-7, -13, 'uuu.........uw uouuu.....uuww .wuu.......ww.'), 0, b)))
        a, g_ = drips(t, ((-4, 1, 8, 2), (5, 2, 9, 13)))
    else:
        L = ((-9, 0), (-13, 1), (-20, 2))[lv - 1]; lift = 2 if walk else 0
        top = curve((1, -12 + b), (-5, -10), (L[0] * .75, -5 - lift), (L[0], L[1] - 3)); low = curve((-1, -3), (L[0] * .4, L[1] - 1), (L[0] * .8, L[1]), (L[0] + 1, L[1] + 1))
        P = lambda u, v: (lerp(top(u)[0], low(u)[0], v), lerp(top(u)[1], low(u)[1], v) + .9 * W_(.5 * u) * u)
        def tone(u, v, x, y): return 'r' if u > .93 else 'w' if u > .9 else 'r' if v > .92 and u > .4 and hashed(x) > .4 else pick('uouuwwuwwwuuww', v)
        ls = [patch(P, tone, 50, 40)]
        if lv == 3:
            j = round(W_(.2)); ls = [sleeve(((-9, -7), (-16, -4), (-20, -7), (-24, -4 + j)))] + ls + [sleeve(((-7, -5), (-14, 1), (-18, 4), (-22, 3 - j)))]
            ground |= smear(fr, t, ((-3, 1, 25, 44, 1, 1.05), (4, 2, 24, 46, 2, 1.05)))
        if lv == 2: ground |= smear(fr, t, ((-2, 1, 8, 26, 3, .9), (0, 2, 8, 34, 4, .95), (3, 1, 8, 22, 6, .85)))
        body = stack(*ls); body.update(rim({p: c for p, c in m.items() if not (p not in hd and fr.part.get(p) == 'cloth')}))
        if lv > 1:
            f, h = boy(mouth, full > .3); body.update(rim(move(f, -9 - lv, (-13 if lv == 2 else -13) - round(9 * full if lv == 3 else 0) + b + round(.8 * W_(.25)))))
        body.update(rim(knot(fr, t, lv)))
        a, g_ = drips(t, ((2, -5, 2, 2),) if lv == 1 else ((3, -5, 2, 2), (-7, 1, 4, 13)))
    if lv == 2 and not walk and 11 <= t < 22:         # the empty mouth opens and what is left in it runs out
        x, y = {'down': (12, 2), 'up': (0, 4), 'right': (-11, 2)}[d]; n = min(7, (t - 10) * 2) if t < 18 else max(0, 2 * (21 - t))
        for i in range(n):
            r = y - 4 + (i if t < 18 else 7 - n + i)
            if r < 7: glow |= {(x - 1, r): 'r', (x, r): 'r' if i % 5 else 'W', (x + 1, r): 'r' if r > y - 2 else 'w'}
        if t > 12: ground |= {(x + a, y + 3 + c_): c for (a, c_), c in rows(-4, 0, '..rrrr.. rrWrrrrw .wrrrww.' if t < 20 else '..rrr... .rrrrw.. ..www...').items()}
    body.update(hd)
    if lv == 3:
        j = round(W_(.2)); body.update({'down': {**move(claw(0), -13, 4 + j), **move(claw(1), 16, 4 - j)}, 'up': {**move(claw(0), -14, 8 + j), **move(claw(1), 11, 10 - j)}, 'right': {**move(claw(1, 1), -27, -5 + j), **move(claw(0, 1), -26, 2 - j)}}[d])
    body.update(cr); body.update(br); glow |= a; ground |= g_; a, g_ = drips(t, ((-9 if d != 'right' else -10, -22, 4, 6),)); glow |= a; ground |= g_
    return finish(body, glow, ground)
