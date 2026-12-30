# parts3_DK_22.py: the pieces of DK_22: the second face in the hair, from behind, from the side and past his ear, the plum cape that shuts behind, the breath
from parts3_DK_26 import *
from eyes3 import spots
CROWN = {1: '''
......WW......
.....Wyyb.....
W...Wy..yb...y
Wy..Wy..yb..yb
WyybWynnybyybn
Wyyyyyyyyybbbn
bbnnbnnbnnbnnk''', 2: '''
......WW......
.....Wssb.....
W...Wy.oyb...y
Wy..Wyuoyb..yb
WyyWWynnybbyyb
WyybWynnybnybn
WWyyyyyyyybbbn
yWyyyyyyybbbbn
bnobnnobnnobnk''', 3: '''
.......WW.......
......Wyyb......
W....WysoybW...y
Wy...Wysoyb...yb
Wyb.WyysouybWyyb
.WybWybsoubyybn.
.WyyWybsoubyybn.
.WWyyWyuuybbbbn.
.yWyyyWyybbbbbn.
.bosbnosbnosbnk.'''}
SHUT = lambda t: t in (14, 15)                         # the one behind blinks
WINK = lambda t: t in (2, 3)                           # the one in front, never both at once
def gaze(t): return -1 if 3 <= t <= 7 else 1 if 18 <= t <= 22 else 0
HAIR = {1: '''
kwwuwwkwuwwk
kwuwwwkwwuwk
kwuwwkkwwuwk
kuwwuookwuwk
kuwuoooouwwk
kwwkkookkwwk
kwwuoooouwwk
kuwwuoouwwwk
kwuwwkkwwwwk
.kwuwwkwwwk.
..kwkwkkwk..''', 2: '''
.kwwuwwkwuwwk.
.kwuwwkkwwuwk.
kwuwwkkkkwwuwk
kuwwkuuuukwwwk
kuwkkooookkwwk
kuwkWkookWkkwk
kwwkkoooukkwwk
kuwwkuouukwuwk
kwuwwkkkkwwuwk
kuwuwwkkwwuwwk
.kwwuwkkwuwwk.
..kkwk..kwkk..''', 3: '''
..kwwuwwkwuwwk..
.kwuwwwkkwwwuwk.
.kuwwkkkkkkwwuk.
kuwwkkuuuukkwwwk
kuwkkuoooookkkwk
kuwkkWkookWkkkwk
kwwkkuooooukkkwk
kwukkuooooukkkwk
koskkkkkkkkkkosk
.kwwkkuooukkwwk.
kuwwwkkkkkkwwwwk
kuwuwk....kwuwwk
kwuwwk....kwuwwk
.kwuk......kwwk.
..kk........kk..'''}
def backhead(fr, t, lv):                              # from behind: the back of a head, and what looks out of its parting
    b = fr.bob; px = rows((-6, -7, -8)[lv - 1], -17, HAIR[lv]); s = sw(fr, t, 1.3)
    if lv == 1: return move(px, 0, b)
    e = {(-3, -12): 'W', (-2, -12): 'k', (1, -12): 'k', (2, -12): 'W'}
    if SHUT(t): e = {k: 'k' for k in e}
    elif gaze(t) < 0: e |= {(-3, -12): 'k', (-2, -12): 'W'}
    elif gaze(t) > 0: e |= {(1, -12): 'W', (2, -12): 'k'}
    px |= e
    if lv == 3: px |= smile(fr, t)
    return {(x + round(s(max(0, (y + 8) / 7))), y + b): c for (x, y), c in px.items()}
def smile(fr, t):                                     # wider than the face it is in; once a loop it goes on growing
    w = keyed(t, [(0, 1), (8, 1), (12, 2), (18, 2), (20, 0), (22, 0)]) if fr.act == 'idle' else 1
    if w < .7: return rows(-3, -10, 'uoooou WWWWWy')
    if w < 1.6: return rows(-4, -10, 'WuoooouW kWWWWWWk')
    return rows(-5, -11, 'W.uoooou.W .WuoooouW. ..WyWWyW..')
def fronthead(fr, t, lv):
    h = headpx(fr); sp = sorted(spots(fr.dir, fr.act, fr.i))
    if lv == 3 or lv == 2 and WINK(t):
        for w, p, q in sp: h[w] = h[p] = 'k'; h[q] = 'u'; h[p[0], p[1] + 1] = 'o'
    elif lv == 1 and fr.act == 'idle' and t < 9: w, p, _ = sp[1]; h[w], h[p] = 'k', 'W'      # he hears it breathe
    return h
def twohead(fr, t, lv):                               # looking right: two profiles under one crown
    b = fr.bob; h = {p: c for p, c in headpx(kit_frame(fr, 'right')).items() if p[1] < -15 + b}; f = 'k' if lv == 3 or lv == 2 and WINK(t) else 'W'
    if lv == 1: g_ = '''
.kwwwowuwwoook
kwuwouwwuowwok
koowukwwuoWkok
kooowwuwwooook
.kkwuwwuwwwwk.
..kwwuwwkkkk..
...kwkwk......'''.replace('oook\n', 'oook.\n', 1)
    else:
        w = 'kk' if SHUT(t) else 'kW'; g_ = f'''
.koookwuooook.
.kowwkwwowwok.
.ko{w}kuwo{f}kok.
kooookwuwooook
.kwwwksowwwwk.
..kkkkkkkkkk..'''
    px = rows(-7, -15, g_)
    if lv == 3:                                       # the one that sleeps goes dim, the other one grins
        px = {(x, y): 'u' if c == 'o' and x > 0 else c for (x, y), c in px.items()} | rows(-7, -12, 'koooo kWWWW .kkkk')
    return {**h, **move(px, 0, b)}
def kit_frame(fr, d):
    import kingkit; return kingkit._frame(fr.act, d, fr.i)
def behind(fr, t, lv):                                # from the front: the ends of the hair behind his neck
    if lv == 1: return {}
    s = sw(fr, t, 1.2); px = rows(-8, -13, 'uw............ww uww..........wuw uwuw........wwuw uwww........wuww .uww........www. ..w..........w..' if lv == 2 else
        'uw............ww uww..........wuw uwuw........wwuw uwww........wuww uwuw........wuww uwww........wwww .uww........www. .uw..........w..')
    return {(x + round(s((y + 13) / 7)), y + fr.bob): c for (x, y), c in px.items()}
def peek(fr, t, lv):                                  # and it looks past his ear
    if lv == 1: return {}
    b = late(fr, t); out = 1 if fr.act == 'walk' else round(keyed(t, [(0, 0), (12, 0), (14, -3), (18, -3), (21, 0)]))
    if lv == 2: return move(rows(5, -15, 'wu. wuuw uoow oWkw uoow wuw.'), out, b)
    return move(rows(5, -16, 'wuu. wuuuw uooow uooow oWkou uooow WWWuw .uuw.'), out, b)
def sw(fr, t, amp, ph=0.):                            # how far cloth and hair hang to a side at depth v
    n, a = (4, amp) if fr.act == 'walk' else (1, amp * .5); return lambda v: a * v * wave(t, n, ph - .3 * v)
PLUM = 'iippppnnpppppnnpppnnnk'
def cape(fr, t, lv, d):
    b = fr.bob; s = sw(fr, t, 1.8); walk = fr.act == 'walk'
    if d == 'up':
        w, y1 = ((10.4, 2), (12, 4), (12.6, 6))[lv - 1]; T = (2, 3, 4)[lv - 1]
        def P(u, v):
            m = abs(2 * u - 1); e = y1 - 2.6 * m ** 2 - 1.6 * (1 - abs(math.sin(pi * T * u)) ** .6)
            return lerp(-6.5, 5.5, u) + (2 * u - 1) * (w - 6) * v ** .75 + s(v), lerp(-9 + b, e, v)
        def tone(u, v, x, y):
            if v > .95: return 'W' if u < .3 else 'y' if u < .6 else 'b'
            if v > .88 and lv > 1: return 'b' if u < .6 else 'n'
            return 'k' if abs(u - .5) < .025 + .01 * v else pick(PLUM, u)
        return patch(P, tone, 60, 50)
    if d == 'down':
        w, y1 = ((10, 0), (12, 0), (14, 1))[lv - 1]
        def P(u, v): m = abs(2 * u - 1); return lerp(-6.5, 5.5, u) + (2 * u - 1) * (w - 6) * v ** .7 + s(v), lerp(-10 + b, y1 - 3 * (1 - m) + 1.4 * m ** 2 * (lv > 1), v)
        return patch(P, lambda u, v, x, y: 'k' if .3 < u < .7 else ('W' if u < .15 else 'y' if u < .5 else 'b') if v > .93 else 'b' if v > .86 and lv > 1 else pick('iippkkkkkkkkkkkkkppppnk', u), 60, 40)
    w, y1 = ((9, 0), (13, 1), (19, 2))[lv - 1]
    if walk: w += (1, 3, 3)[lv - 1]; y1 -= 1
    top = curve((-2, -10 + b), (-5, -8), (-w * .62, -4), (-w, y1 - 2)); low = curve((1, -9 + b), (-1, -4), (-w * .3, y1), (-w + 1, y1 + 1))
    def P(u, v):
        a, c = top(u), low(u); k = s(u) * .7; return lerp(a[0], c[0], v), lerp(a[1], c[1], v) + k
    return patch(P, lambda u, v, x, y: 'y' if v > .93 and u > .4 or u > .95 else 'b' if v > .82 and u > .5 and lv > 1 else pick('iipppppnnnpppnnk', v), 60, 40)
def clasps(fr, t, lv):                                # it shuts behind: straps down the spine, a buckle on each
    if lv == 1: return {**rows(-2, -5 + fr.bob, 'Wyyb'), **rows(-2, -2, 'Wyyb')}
    o = {**rows(-3, -4, 'Wysoyb'), **rows(-3, 0, 'Wysoyb')}
    return o if lv == 2 else {**o, **rows(-3, 4, 'Wysoyb')}
def coat(fr, d):
    b = fr.bob
    if d == 'down': return patch(lambda u, v: (lerp(-4.4, 3.4, u) + (2 * u - 1) * max(0, v - .5), lerp(-9 + b, -4, v)), lambda u, v, x, y: pick('nkkkknkkkk', u), 30, 24)
    return patch(lambda u, v: (lerp(-2.6, 1.8, u) + (u - .3) * 1.4 * max(0, v - .4), lerp(-9 + b, -2, v)), lambda u, v, x, y: 'n' if v > .93 else pick('knkkkkn', u), 24, 24)
def capelet(fr, lv, d):                               # over the shoulders, no opening in front: it shuts behind
    b = fr.bob
    if d == 'down': return rows(-7, -10 + b, '''
...ipppppnn...
.iipppnpppnnn.
iippppnppppnnk
ippppnnpppnnnk
WyppnWyybnnbbb
.WyyW....bbb..'''.replace('Wyyb', 'syyo' if lv == 3 else 'Wyyb').replace('WyyW', 'WsyW' if lv == 3 else 'WyyW'))
    return rows(-4, -10 + b, '''
.ipppn
iippnnn
yyppnbb
.WyyyW.''')
PUFF = ('.Wy Wyb', '.WWy. WWWyb .yyb.', '..WWy. WWWWyb yWWyyb .yybb.', '.WW..y WW..yb y..yb. .yb...', '.W..y. ....b. y.....')
def breath(fr, t, lv, d):                             # the other one breathes
    a = (t + 2) % 24
    if a > 11: return {}
    i = min(4, a * 5 // 12); k = a / 12
    x, y = {'up': (2 + 11 * k ** .6, -9 - 4 * k), 'down': ((7, 10, 11)[lv - 1] + 5 * k, -11 - 4 * k), 'right': (-12 - 6 * k, -11 - 3 * k)}[d]
    return rows(round(x), round(y), PUFF[i])
