# lurefx_moves.py: what the Lure leaves for the game to lay, a picture a phase, an angle or a size: his lamps on the crest, the Comet (eyes.py) in flight, at rest and going through a foe,
# the light's own hits, the coat's throw, the sun of The Last One with what it leaves. round the place it belongs to: a lamp's middle, a foe's middle, or the grass under it.
# not here, the pen's: smears, the lit grass, the coat, the skins that run up him, the wave in the turf, the sun's tail, black fry (scratch/alien/lure_game/pen.py)
from game import *
import lure as base, lastone as LO, eyes, body_lamp
from lure import INKS, EDGE, rim
TAU = math.tau; FLY = (-90, -78, -66, -54, *range(-42, 43, 6), 54, 66, 78, 90); FEW = (-90, -66, *range(-42, 43, 14), 66, 90); STEEP = (-32, -16, 0, 16, 32); SMALL = (.62, .74, .86)
LOOKS = [(x, y) for y in (-.4, .3, 1.0) for x in (-2.3, -1.15, 0, 1.15, 2.3)]; MARKS = {'mark12': 12, 'mark26': 26}; STING = {'sting10': 1.0, 'sting12': 1.2, 'sting14': 1.4}
SUN = 40
def lamp_px(l, f, j, t, i=None):                     # lamp j as it sits on him, round the middle of its place: one of 64 frames, blinks and all
    was = list(body_lamp.NOW); body_lamp.NOW[0] = t
    try: P_, _, B = alien.picked('lampb', l, f)
    finally: body_lamp.NOW[0] = was[0]
    q = P_[f'lamp{j}']; r = q['rows']; ax, ay = body_lamp.AT['lampb', l, f][j - 1]; i = t // 4 % 8 if i is None else i
    return {(math.floor(q['x'] - 32 - ax + .5) + x, math.floor(q['y'] - 46 - ay + .5) + y): B[c][i] if c in B else c for y, row in enumerate(r) for x, c in enumerate(row) if c != '.'}
def lid_px(l, f, j):                                 # its place, shut
    P_, _, B = alien.picked('lampb', l, f)
    if 'lids' not in P_: return {}
    q, s = P_[f'lamp{j}'], P_['lids']; h, w = len(q['rows']), max(map(len, q['rows'])); X, Y = q['x'] - s['x'], q['y'] - s['y']; ax, ay = body_lamp.AT['lampb', l, f][j - 1]
    return {(math.floor(q['x'] - 32 - ax + .5) + x, math.floor(q['y'] - 46 - ay + .5) + y): c for y, row in enumerate(s['rows'][Y:Y + h]) for x, c in enumerate(row[X:X + w]) if c != '.'}
def whole(fr):                                       # what is over 80 px both ways goes into four pictures with names of their own: game.py split() gives two of the four one name and loses px
    for k in fr:
        L = {}
        for n, px in k.L.items():
            cut_ = [(max(s) + min(s)) // 2 if max(s) - min(s) >= MOST else 999 for s in ([q[a] for q in px] for a in (0, 1))]
            for (x, y), c in px.items(): t = 'x' * (x > cut_[0]) + 'y' * (y > cut_[1]); L.setdefault((n or 'body') + t if t else n, {})[x, y] = c
        k.L = L
    return fr
def one_(px, ticks=2, **more): return Frame({k: v for k, v in {'': px, **more}.items() if v}, ticks)
class Nobody(Alien):
    def draw(s, sc): pass
def stage_(c, x, y, level, f):                       # a stage without him, for what the kit hangs into c.each
    me = Nobody(c, x, y, 'lampb', level, f); me.hidden = True; c.lu = type('L', (), dict(l=level, mote=lambda s, *a, **k: None, blades=lambda s, *a, **k: None))(); c.on = dict(n=0, hit=0, show=0); return me
def drawn(fn, n, level, part=lambda r, me: '' if not r.flat else 'uflat', f='right', seed=4):
    def s(me): random.seed(seed); fn(me.c, me.x, me.y); yield from wait(n)
    return [k for k in film(stage_, s, level, f, part, go=False) if k.L]
class Foe_:                                          # who is struck: he stands, his middle is where the picture lies
    lift = vx = 0; hidden = False
    def __init__(s, x, y, big): s.x, s.y, s.big, s.high = x, y, big, 14 if big else 9
    def hit(s, *a, **k): pass
def sting(size, level, big=False, seed=4):           # round the foe's feet; level 3 its hooks: drawn on a foe that flies off 2 px a frame, their way back is their own
    def fn(c, x, y):
        o = Foe_(x, y, big); c.sting_ = o; base.sting(c, o, 2.0, size=size)
        def go():
            for i in range(14): o.x += 2.0 * (i > 5); yield
        c.go(go())
    return drawn(fn, 14 if level == 3 else 6 + level, level, seed=seed)
def birth(level, k, f):                              # Comet.birth: its place in the crest flares, the eye is torn out as small as it is; round the lamp's place
    l = level; back = {}; turn = dict(right=0, down=-26, up=26)[f]
    if k < 0:
        for j, g in enumerate((112, 158, 70)): g += turn; n = (3, 5, 7.5, 9)[k + 4] * (1, .8, .6)[j] * (.85, 1, 1.05)[l - 1]; a = math.radians(g); back.update(eyes.lens(-g, n / 2, (1.2, 1.5, 1.8, 1.9)[k + 4], lambda p, v: ('W' if k > -3 and p < -.1 else 'y') if l == 1 else ('s' if p < 0 else 'o') if l == 2 else ('s' if abs(v) > .35 or p > .3 else 'k'), (round(math.cos(a) * (2.5 + n / 2)), round(-math.sin(a) * (2.5 + n / 2)))))
        return one_(eyes.little(l, dict(right=(2, 0), down=(0, 1.4), up=(0, -1.4))[f], 1, 3.6, 2.9, 2.5, .8) if k > -3 else {}, ubirth=rim(back, 'nkk'[l - 1]))
    for j, g in enumerate((158, 214, 262)): g += dict(right=0, down=56, up=-124)[f]; n = (5, 9, 7, 4)[k] * (1.1, .8, .65)[j] * (.8, .95, 1.1)[l - 1]; o = (1, 3, 6, 9)[k]; a = math.radians(g); back.update(eyes.lens(g, n / 2, (1.5, 1.6, 1.2, .8)[k], lambda p, v: 'W' if k < 1 and abs(v) < .4 else 'yos'[l - 1], (round(math.cos(a) * (o + n / 2)), round(math.sin(a) * (o + n / 2)))))
    return one_({}, ubirth=rim(back, 'k'))
def through(level, g, k, slim):                      # Comet.hit: the great eye torn open across him, k 0 1, then its two lids blown off his far side; round his middle
    l = level; sz = (.88, 1, 1.12)[l - 1] * (.72 if slim else 1); ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g))
    if k < 2: a, b, o = ((9, 3.4, -2), (13.5, 5.2, 4))[k]; return moved_(rim(eyes.aimed(eyes.eyed(l, a * sz, a * .9 * sz, b * sz, b * .9 * sz, (1.5, .2), b * .8 * sz, 1, 1.4, (1, 1.7)[k], 1.8), g, (a * sz, b * sz)), 'k'), ca * o, sa * o)
    j = k - 2; return eyes.edged([eyes.flung(l, f_, (11, 10.5, 9, 7, 4.5)[j] * sz, (3, 2.8, 2.3, 1.7, 1.1)[j] * sz, g, 1, 12 * j + 6, (6, 9, 11.5, 13.5, 15)[j] * sz, (3.6, 5.6, 7.4, 8.8, 10)[j] * sz) for f_ in (-1, 1)], 'nkk'[l - 1])
def upright(level, w, k):                            # new: the same for one that flies up (w -1) or down the view (1): the eye lies level, both lids are blown on along its way
    sz = (.88, 1, 1.12)[level - 1]
    if k < 2: return moved_(through(level, 0, k, False), -(-2, 4)[k], (-2, 4)[k] * w)
    j = k - 2; parts = [moved_(eyes.flung(level, f_, (11, 10.5, 9, 7, 4.5)[j] * sz, (3, 2.8, 2.3, 1.7, 1.1)[j] * sz, 0, 1, 0, 0, (3.6, 5.6, 7.4, 8.8, 10)[j] * sz), 0, w * (3, 6, 8.5, 10.5, 12)[j] * sz * (1.15 if f_ == w else .8)) for f_ in (-1, 1)]; return eyes.edged(parts, 'nkk'[level - 1])
def tear(level, g, k):                               # Comet.tear: he bleeds light already, or the lamp is only led: a short slit through him, one lid off him
    l = level; ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); parts = []
    if k < 4: a = (6, 9, 8, 5)[k]; o = (-2, 4, 9, 12)[k]; parts.append(eyes.lens(g, a, (1.6, 1.1, .8, .6)[k], lambda p, v: 'W' if abs(v) < .5 and p > -.4 and k < 3 else 'yos'[l - 1], (round(ca * o), round(sa * o))))
    if k: j = k - 1; parts.append(eyes.flung(l, -1, (6, 7, 6.5, 5.5, 4)[j], (2, 2, 1.8, 1.4, 1)[j], g, 1, 14 * j + 8, (9, 12, 14.5, 16.5, 18)[j], (6, 7.4, 8.6, 9.6, 10.2)[j]))
    return eyes.edged(parts, 'nkk'[l - 1])
def moved_(px, dx, dy): return {(round(x + dx), round(y + dy)): c for (x, y), c in px.items()}
def lick(level, i, n=20):                            # what is left of the smear stands up off a resting eye and licks: Comet.rest, its rates bent to one round of 20 frames; for one that flew to the right
    l = level; w = -1; u = i * TAU / n; h = 6.5 + 1.4 * math.sin(u) + (0, .5, 1.5)[l - 1]; q = []
    for a, m_, b in ((4, 1, 1.35), (2, .6, 1.0))[:1 if l == 1 else 2]:
        W = [(w * (a + j * .3 + 1.2 * math.sin(j * .3 - u + a) * j / 14), -.8 - j * .4) for j in range(round(h * 2 * m_) + 3)]
        q.append(eyes.lick(W, 0, len(W), lambda m: 0, b, lambda m, v: ('y' if m < .5 else 'b') if l == 1 else ('s' if m < .4 else 'o' if m < .75 else 'r') if l == 2 else ('s' if v * w > .1 or m > .7 else 'k')))
    if i < 9: q.append(eyes.lens(-90, 1.8 - i * .1, .7, lambda p, v: 'yos'[l - 1], (round(w * (6.5 + .6 * h + .5 * math.sin(u))), round(-h - 1 - i * .5))))
    return eyes.edged(q, 'nkk'[l - 1])
def glow(level, i):                                  # the flicker of its light on the grass right under it
    l = level; _, B, C, D = INKS[l]; r = (7, 8, 9)[l - 1] + noise2(i, 0, 5) * 2.5
    return {(a, b + 1): B if abs(a) < r * .55 else C if l < 3 else 'n' for a in range(-10, 11) if abs(a) < r for b in range(-2, 3) if abs(b) <= 2.2 * (1 - (a / r) ** 2) and noise2(a // 2, b * 3 + i, 11) > .5}
def drip(i): return rim({(0, 0): 'W', (0, -1): 'W', (0, -2): 'y', (1, 0): 'y'}, 'b') if i == 0 else ({(-2, -1): 'W', (2, -1): 'W', (0, 0): 'y', (-1, 0): 'W', (1, 0): 'y'}, {(-3, -1): 'y', (3, -1): 'y', (-1, 0): 'y', (0, 0): 'W', (1, 0): 'y', (-2, 0): 'b', (2, 0): 'b'}, {(0, 0): 'y', (-1, 0): 'b', (1, 0): 'b'})[i - 1]
def moth(i): return {(0, 0): 'W', (1, 0): 's', (0, 1): 's'} if i == 3 else {**{a: 's' for a in (((-1, -2), (1, -2), (-1, -1), (1, -1)), ((-2, 0), (2, 0), (-1, 0), (1, 0)), ((-1, 1), (1, 1)))[i]}, (0, 0): 'o'}
# ---- the sun. in his hand and in the air round its middle; on the grass round the spot it stands on, cut by the grass
def corona(l, r, i, k):
    w = i * TAU / SUN; src = LO.corona
    if l == 1: return _with(src, l, r, w, k, ('t * .2', 'W_'), ('t * .33', '2 * W_'))
    if l == 2: return _with(src, l, r, w, k, ('t * .55', '4 * W_'), ('t * .5', '3 * W_'))
    return _with(src, l, r, w, k, ('t * .11', 'W_'), ('t * .23', '2 * W_'), ('t * .3', '2 * W_'))
@functools.lru_cache(maxsize=None)
def _bent(fn, *swaps):                               # the kit's own function, only its rates changed: one source for its look
    import inspect
    s = inspect.getsource(fn)
    for a, b in sorted(swaps, key=lambda q: -len(q[0])): assert a in s, (fn.__name__, a); s = s.replace(a, b)
    g = dict(vars(LO)); exec(s, g); return g
def _with(fn, l, r, w, k, *swaps): g = _bent(fn, *[(a, b) for a, b in swaps]); g['W_'] = w; return g[fn.__name__](l, r, 0, k)
def sun(l, r, i, k=1.0, look=0.0, sy=1.0, slit=1.0):
    g = _bent(LO.sun, ('t * .25', '2 * W_'), ('t // 5', 'I_ // 5')); g['corona'] = lambda l_, r_, t_, k_: corona(l_, r_, i, k_); g['W_'] = i % SUN * TAU / SUN; g['I_'] = i % SUN; return g['sun'](l, r, 0, k, look, sy, slit)
def grown_sun(l):                                    # r and k of it from the first lamp in his hand to the heave: last() of lastone.py
    beat = (9, 7, 5)[l - 1]; r = 0; k = 0; out = []
    for n in range(beat, beat * l + 11):
        i, a = divmod(n, beat); i = min(i, l) - 1; a = n - (i + 1) * beat; r1 = LO.SUNR[l - 1] * (i + 1) / l; r0 = LO.SUNR[l - 1] * i / l; r = (lerp(r0, r1, .75), r1 * 1.3, r1 * 1.12, r1)[min(3, a)]; k = min(1, k + .06) if r > 4 else 0; out.append((r, k))
    return out
def cut(px, U): return {(x, y - U): c for (x, y), c in px.items() if y <= U + 1}
def suns(name, l):
    r = LO.SUNR[l - 1]; n0 = len(grown_sun(l)); k0 = grown_sun(l)[-1][1]
    if name == 'sun_in': return [one_(sun(l, a, i - n0, k)) for i, (a, k) in enumerate(grown_sun(l))]
    if name == 'sun_fly': return [one_(sun(l, r, i, k0 + (1 - k0) * min(1, i / 6), sy=1 + .12 * (i > 7))) for i in range(12)]
    if name == 'sun_land': return [one_(cut(sun(l, r, 12 + i - 16, sy=a), round(r * a - 2))) for i, a in enumerate((.72, .82, 1.1, 1))]
    if name == 'sun_fish': return [one_(cut(sun(l, r, i, look=.8 * math.sin(i * TAU / SUN)), round(r - 2 + 1.4 * math.sin(2 * i * TAU / SUN)))) for i in range(SUN)]
    if name[:7] == 'sun_tug': d = 6 if name[-1] == '1' else 9; u = r - 2; return [one_(cut(sun(l, r, i, slit=.5 if i < 4 else 1), round(u - d * (.7, 1)[i] if i < 2 else lerp(u - d, u, EASE['both']((i - 1) / 4))))) for i in range(6)]
    return [one_(cut(sun(l, r, i, 1 - .5 * k), round(lerp(r - 2, -r - 14, k)))) for i in range(3) for k in (EASE['into']((i + 1) / 3),)]
def pool(l): return drawn(lambda c, x, y: LO.left(c, x, y, 1, base.BEAST[1][4] * LO.SIZE[0]), 34, 1)
def fires(l):                                        # what stands before who is in the hole, and what behind
    return drawn(lambda c, x, y: LO.left(c, x, y, 2, base.BEAST[2][4] * LO.SIZE[1]), 28, 2, lambda r, me: ('' if max(b for _, b in r.px) > 0 else 'uback'))
def jet():                                           # out of the right gill, round the beast's foot
    out = []; z = LO.SIZE[1]; W0 = base.BEAST[2][1] * z
    for i in range(14):
        k = i / 14; px = {}
        for j, (o, h, w) in reversed(list(enumerate(((5, 36, 10), (20, 28, 10), (34, 17, 8))))):
            q = k * 1.35 - j * .13
            if 0 < q < 1: px.update(moved_(rim(base.tongues(q, h, 2, 1.3, 40 + j * 7, w), 'k'), round(W0 + o), 1 - j))
        if px: out.append(one_(px))
    return out
def own_lamp(part_):                                 # level 3: one of the huge one's lamps, awake in the torn grass as an eye over water: up 7 frames, a round of 48, down 5
    def fn(c, x, y):
        d = base.own_lamp(c, x, y, 0)
        if part_ == 'own_out': c.own_off = 5
    fr = drawn(fn, 7 if part_ == 'own_in' else 55 if part_ == 'own' else 5, 3) if part_ != 'own_out' else None
    if part_ == 'own_out': return [k for k in reversed(own_lamp('own_in'))][1:6]
    return fr[7:] if part_ == 'own' else fr
NAMES = ('lamp1', 'lamp2', 'lamp3', 'flick1', 'flick2', 'flick3', 'lid1', 'lid2', 'lid3', 'fly', 'led', *(f'small{round(q * 100)}' for q in SMALL), 'look100', 'look86', 'look70', 'look10', 'lick', 'glow', 'birth',
    *(f'hit{j}' for j in range(5)), 'hitup', 'hitdown', *(f'slim{j}' for j in range(5)), *(f'tear{j}' for j in range(5)), 'shard1', 'shard2', 'shard3', 'wound', *MARKS, 'flare', *STING, 'hooks', 'hooksbig', 'throw', 'drip', 'moth',
    'sun_in', 'sun_fly', 'sun_land', 'sun_fish', 'sun_tug1', 'sun_tug2', 'sun_sink', 'pool', 'fires', 'jet', 'own_in', 'own', 'own_out')
ONLY = {n: ('right',) for n in NAMES if n[:4] not in ('lamp', 'flic', 'lid1', 'lid2', 'lid3', 'birt')}
def moves(name, f, level):
    l = level; stem = name.rstrip('0123456789'); num = int(name[len(stem):] or 0)
    if stem in ('lamp', 'flick', 'lid') and num > l: return []
    if stem == 'lamp': return [one_(lamp_px(l, f, num, t)) for t in range(64)]
    if stem == 'lid': px = lid_px(l, f, num); return [one_(px)] if px else []
    if stem == 'flick': px = lamp_px(l, f, num, 0); return [one_({q: {1: dict(y='W', b='y'), 2: dict(W='b', y='n', b='n')}.get(m, {}).get(c, c) for q, c in px.items()}) for m in body_lamp.FLICK]
    if stem == 'fly': return [one_(eyes.eyeball(l, g, 7.6, 4.1)) for g in FLY]
    if stem == 'led': return [one_(eyes.eyeball(l, g, 6.6, 4.1, 1.3 * (l == 1))) for g in FLY]
    if stem == 'small': return [one_(eyes.eyeball(l, g, 6.6 * num / 100, 4.1 * (num / 100) ** .7)) for g in FEW]
    if stem == 'look': return [one_(eyes.little(l, q, num / 100)) for q in LOOKS]
    if stem == 'lick': return [one_(lick(l, i)) for i in range(20)]
    if stem == 'glow': return [one_(glow(l, i), 6) for i in range(8)]
    if stem == 'birth': return [birth(l, k, f) for k in range(-4, 4)]
    if stem in ('hit', 'slim'): return [one_(through(l, STEEP[num], k, stem == 'slim')) for k in range(7 if stem == 'hit' else 5)]
    if stem in ('hitup', 'hitdown'): return [one_(upright(l, -1 if stem == 'hitup' else 1, k)) for k in range(7)]
    if stem == 'tear': return [one_(tear(l, STEEP[num], k)) for k in range(6)]
    if stem == 'shard': r = (5, 3.8, 2.6)[num - 1]; return [one_(rim(eyes.lens(a, r, 1.5 if num == 1 else 1, lambda p, v: ('W' if p > -.2 else 'y') if l == 1 else ('W' if p > .3 else 's' if p > -.3 else 'o') if l == 2 else ('W' if p > .4 else 's')), 'nkk'[l - 1])) for a in range(-90, 91, 30)]
    if stem == 'wound': return [one_(eyes.wound(k, 1)) for k in range(2, 20)] if l == 3 else []
    if stem == 'mark': return every(drawn(lambda c, x, y: base.mark(c, x, y, num, l), 40, l), 4)
    if stem == 'flare':
        if l == 1: return []
        def fn(c, x, y): b = base.Lamp(0); b.x, b.y, b.up = x, y, 13; c.me.x -= 90; base.burstlight(c, b, (0, 27, 32)[l - 1])
        out = [one_({(x - 90, y): c for (x, y), c in k.L[''].items()}) for k in drawn(fn, 11, l, lambda r, me: '' if not r.flat else None) if '' in k.L]; return whole(out)
    if stem == 'sting': return sting(num / 10, l) if l < 3 else []
    if stem == 'hooks': return sting(1.0, 3) if l == 3 else []
    if stem == 'hooksbig': return sting(1.4, 3, True) if l == 3 else []
    if stem == 'throw': return drawn(lambda c, x, y: base.crest(c, x, y, 12, l, 1), 14, l, lambda r, me: None if r.flat else '' if r.z > -4 else 'ufoot')
    if stem == 'drip': return [one_(drip(i)) for i in range(4)] if l == 1 else []
    if stem == 'moth': return [one_(moth(i)) for i in range(4)] if l == 2 else []
    if stem[:3] == 'sun': return suns(name, l)
    if stem == 'pool': return every(pool(l), 2) if l == 1 else []
    if stem == 'fires': return fires(l) if l == 2 else []
    if stem == 'jet': return jet() if l == 2 else []
    if stem[:3] == 'own': return own_lamp(name) if l == 3 else []
def every(fr, n): out = fr[::n]; [setattr(k, 'ticks', 2 * n) for k in out]; return out
