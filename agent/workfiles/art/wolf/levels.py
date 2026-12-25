# levels.py: his levels 2 and 3, the breaker, turned: from brown to dark blue, the fur of his back a purple swell: level 2 one heavy roll that curls over behind his nape, level 3 two that run up his back and never lie still, a blow throws their lips forward
import math
import numpy as np
import beast
from scene import *
from beast import Form, V, Q
FORM = {2: Form(1, m=.3, coat=1, claw=2), 3: Form(2, m=.9, coat=1, claw=3)}
class Coat:                                         # letters lit, shade by part; ear: outside, its shade, inside; back: lit, shade, lip
    def __init__(s, **k): s.__dict__ = k
COAT = {2: Coat(fur='wk', fore='nk', hind='wk', back='pwp', face='uw', muzzle='uw', cheek='nk', crown='nk', ear='nkb', eyes='so'),
        3: Coat(fur='nk', fore='nk', hind='nk', back='pnb', face='nk', muzzle='nk', cheek='nk', crown='nk', ear='kkb', eyes='Wy')}
EAR = {(x, y - 10): c for y, q in enumerate(('.k', '.kk', 'kEk', 'kEEk')) for x, c in enumerate(q) if c != '.'}      # level 3's long ears, laid over the drawn ones
LONG_EARS = dict(front={(x - 7, y): c for (x, y), c in EAR.items()}, side={(x - 3, y): c for (x, y), c in EAR.items()})
LONG_EARS['front'].update({(-x, y): 'D' if c == 'E' else c for (x, y), c in LONG_EARS['front'].items()}); LONG_EARS['back'] = LONG_EARS['front']
PHASES = 12
CALM = (0, 0)                                       # me.wave: where the swell is, the lip snapping 0 to 2
# ---- his own back, swollen: a hide of masses along his spine, crests that run over it, each with a torn lip forward and an ink hollow under it
SPINE = ((-10.5, 14.), (-7.5, 18.), (-4., 21.6), (-.5, 24.4)); LONG = 14.43
def spine(u):                                       # a place on his back line at rest (fwd, up) and the way it runs there
    k = u * 3; i = max(0, min(2, int(k))); k -= i; a, b = SPINE[i], SPINE[i + 1]; d = b[0] - a[0], b[1] - a[1]; n = math.hypot(*d); return a[0] + d[0] * k, a[1] + d[1] * k, d[0] / n, d[1] / n
def along(p): y, z = p[1] / Q + 10.5, p[2] - 14; return y * .693 + z * .721, z * .693 - y * .721        # a point of him -> how far from rump to nape, how far over his old back line
def waves(lv, st):                                  # -> [(place 0 rump to 1 nape, height 0 to 1, how far its lip hangs over)]; the last one stands at the nape
    ph, snap = st; f = ph / PHASES
    if lv == 2: return [(-.1 + .95 * f, .85 * math.sin(math.pi * f) ** .7 if f else 0, .5), (.8, 1 - .35 * (f > .85), 1 + .3 * snap + .35 * (f > .6))]
    return [(-.2 + .46 * f, .85 * max(0, f - .15) / .85, .6), (.26 + .54 * f, .85 + .15 * f, .7 + .3 * f), (.8 + .1 * f, max(0, 1 - f * 1.2), 1 + .3 * snap + .8 * min(f, .5))]
UP = {2: (0, .6, 1.2, .4), 3: (6.4, 5.8, 3.8, .8)}; CREST = {2: (2.7, 4.2, 4.4), 3: (2.8, 5, 5)}      # the hide over his back line; a crest: up, lip, half width
def swollen(B, F, lv, P, st):
    T = F.T; up, lip_, wide = CREST[lv]; big = lv - 2; q = []
    for u, h, w, r in zip((0, .36, .7, .96), UP[lv], (1.4, 2.8, 3.8, 2.6), (3.4, 4.0, 4.4, 4.0)): y, z, c, s = spine(u); o = h - r; q.append(((w + big * .8), y - s * o, z + c * o, r))
    for s in (-1, 1):
        for (x, y, z, r), (x2, y2, z2, r2) in zip(q, q[1:]): B.cap(T((s * x, y, z)), T((s * x2, y2, z2)), r, r2, 'swell', 'body', 2)
        o = F.w + 1.5 + 2.1 * big; r = 3.2 + .6 * big; B.cap(T((s * 4.4, -2.6, 19.6)), T((s * (o - 1.8), 0, 17.4)), r + .3, r, 'swell', 'body', 2).cap(T((s * (o - 1.8), 0, 17.4)), T((s * o, 2.2, 13.6)), r, 1.9, 'swell', 'body', 1.6)
        for y, z, d, n in ((-1.2, 18.6, (.8, -.7, .1), 3), (0, 16, (.9, -.6, -.4), 3.2), (1.2, 14.4, (.6, -.4, -1), 3)): B.tuft(T((s * (o - .6), y, z)), F.D((s * d[0], d[1], d[2])), n * (.8 + .3 * big) + .2, 1.7, 'swell', 'body', 1)
    for u, h, curl in waves(lv, st):
        y, z, c, s = spine(u); o = float(np.interp(u, (0, .36, .7, .96), UP[lv])); w = wide * (.78 + .22 * max(0, min(1, u))); at = lambda x, f, n: T((x, y + c * f - s * (o + n), z + s * f + c * (o + n)))
        for x, m in ((-w, .8), (-w * .5, 1.15), (0, .85), (w * .5, 1.1), (w, .9)):
            e = up * h - (x / w) ** 2 * 2.6; B.cap(at(x, -2.6, -1.6), at(x, .4, e - 1.4), 1.6, 1.5, 'crest', 'body', 1.6)
            L = lip_ * curl * h * m; B.cap(at(x, .4, e - 1.4), at(x, .4 + L * .6, e - 1.3), 1.5, 1.2, 'crest', 'body', .8).cap(at(x, .4 + L * .6, e - 1.3), at(x, .4 + L, e - 1.8 - curl * h), 1.2, .4, 'crest', 'body', .6)
def ramp(r, v): return r[0] if v > .02 else r[1]
def head(px, view, jaw, lv, st):                    # the drawn face stays px for px in its lines and eyes' place, in his level's colours
    out = {}; L = COAT[lv]; px = dict(px)
    if lv == 3:
        ears = LONG_EARS[view]; px.update(ears)
        for (x, y), c in ears.items():
            if c != 'k': [px.setdefault((x + a, y + b), 'k') for a, b in beast.N4]
    for (x, y), c in px.items():
        zone = L.muzzle if view != 'back' and y >= 3 and (abs(x) <= 4 if view == 'front' else x >= 4) else L.cheek if view != 'back' and y >= 1 and (abs(x) >= 5 if view == 'front' else x <= 1) else L.face
        if view == 'front' and y < -2: c = dict(u='P', w='Q').get(c, c)
        out[x, y] = dict(E=L.ear[0], D=L.ear[1], i=L.ear[2], P=L.crown[0], Q=L.crown[1], u=zone[0], w=zone[1], s=L.eyes[0], o=L.eyes[1]).get(c, c)
    return out
def colour(lv, st, i, facing, own, name, v, p, x, y):    # the back in the swell's colours, in teeth down into his coat; the ink under each lip
    st = st or CALM; L = COAT[lv]; q = p - V(0, 0, beast.BREATH[i % 8] * .9); s, h = along(q)
    if name in ('claw', 'nose'): return own()
    if name == 'paw': return 'n' if v > .15 else 'k'
    if name in ('head', 'ear', 'brow', 'muzzle', 'jaw', 'cheek'): return ramp(L.crown if name in ('head', 'ear', 'brow') else L.cheek if name == 'cheek' else L.muzzle, v)
    tear = abs((p[0] * .9 + s * .8 + 60) % 4.6 - 2.3) * 1.5; tear *= 2 if facing == 'down' and p[1] < -1 else 1; back = L.back
    if name == 'fore': return ramp(L.fore, v)
    if name in ('swell', 'crest', 'body', 'mane'):
        for n, (u, k, curl) in enumerate(waves(lv, st)[::-1]):
            if k < .3: continue
            top = float(np.interp(u, (0, .36, .7, .96), UP[lv])) + CREST[lv][0] * k - 1.6; q = s - u * LONG - .6 - max(0, h + 1) * .35 * curl - (0, .5, 0, .9)[int(p[0] * .7 + 40) % 4]
            if facing == 'down' and p[1] < -1 and h > 0 and abs(p[0]) < 8:       # from behind we look up his back: a crest is a bowed edge that runs away from us, lit under its ink
                e = s - u * LONG + (p[0] / 5) ** 2 - .8 * (int(p[0] * .5 + 40) % 2)
                if -5.4 < e < -3.6 and k > .5 and abs(p[0]) < 6.5: return 'k'
                if -1 < e < 1.4 and v > .1: return back[2]
            elif (abs(p[0]) < 7 or facing != 'down') and -1.8 < h < top - .4 and 0 < q < (3 if not n else 2.2) * min(1, (h + 2.6) / 2.2): return 'k'
            if -(1.4 + .6 * lv - .6) < q <= 0 and v > .3 and h > top - 2.2: return back[2]
        if (facing != 'down' or p[1] > -1 or s > -6.2 + tear) and h > -((1, 5) if name != 'swell' else (5.2, 13) if facing == 'down' else (1.6, 7.6))[lv - 2] + tear: return back[0] if v > .16 else back[1] if v > -.2 else 'k'
    if name == 'arm' and p[2] < 14 - tear * .7: return ramp(L.fore, v)
    if lv == 2 and facing == 'down' and name == 'arm' and p[2] > 17 + tear * .8: return back[0] if v > .3 else back[1] if v > .02 else 'k'
    if name in ('leg', 'haunch', 'tail') and p[2] > 6 + tear: return ramp(L.hind, v)
    return ramp(L.fur, v)
def mass(B, F, lv, i, P):                           # the picked coat's own ridge makes room for the swell
    own = B.g.get('body'); B.p = [p for p in B.p if not (p[5] == 'mane' and p[0] == 'c' and p[6] == own)]; swollen(B, F, lv, P, P.wave or CALM)
# ---- what comes off him
def cells_(*rows): return {(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
HOOK = (cells_('.kkk.', 'kbppk', 'kpkkp', '.k..k'), cells_('.kkk', 'kbpk', 'kpk.', '.k..'), cells_('.kk', 'kpk', '.k.'))
TUFT = (cells_('..kkk..', '.kbbpk.', 'kbppppk', 'kppnkkp', '.kpk..k', '..k....'), cells_('kk.....', 'kbkkk..', '.kbppkk', '.kpppnk', 'kppnkk.', '.kkk...'), cells_('...kk..', '.kkbpk.', 'kbpppk.', '.kppnkk', '..knppk', '...kkk.'))
LAIN = (cells_('.kkkkk.', 'kbpppnk', '.kkkkk.'), cells_('.kkkk', 'kppnk', '.kkk.'), cells_('kpnk'))
def add(c, *new):
    if not hasattr(c, 'surf'):
        c.surf = []
        def d(sc, t):
            for q in c.surf: q.draw(sc)
            c.surf = [q for q in c.surf if q.step()]
        c.each.append(d)
    c.surf += new
def dyed(px, lv): L = COAT[lv]; return {q: dict(p=L.back[0], n=L.back[1], b=L.back[2]).get(c, c) for q, c in px.items()}
class Bit:                                          # a hook of spray, or a torn tuft: flies, tumbles, sinks; a tuft lies, gets thin from its ends, is gone
    def __init__(s, kind, x, y, up, vx, vy, vu, g=.2, life=14, lv=3, drag=.95, me=None): s.me = me; s.kind, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.life, s.lv, s.drag, s.t, s.lie, s.p = kind, x, y, up, vx, vy, vu, g, life, lv, drag, 0, 0, random.randrange(3)
    def step(s):
        s.t += 1
        if s.lie: s.lie += 1; return s.lie < 40
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.vx *= s.drag
        if s.up <= 0: s.up = 0; s.lie = s.kind == 'tuft'; return bool(s.lie)
        return s.kind == 'tuft' or s.t < s.life
    def draw(s, sc):
        m = s.me
        if m and not s.lie and abs(s.x - m.x - m.at('mouth')[0] + 5 * m.f) < 13 and abs(m.lift - m.at('mouth')[1] + 3 - s.up) < 10: return       # never on his face
        g = LAIN[min(2, s.lie // 14)] if s.lie else TUFT[(s.t // 4 + s.p) % 3] if s.kind == 'tuft' else HOOK[min(2, 3 * s.t // s.life)]; w = -1 if s.vx < 0 else 1; px = {((x - 3) * w, y - 2): c for (x, y), c in dyed(g, s.lv).items()}
        sc.flat(Cell(px), s.x, s.y) if s.lie else sc.put(Cell(px, True), s.x, s.y + 2, lift=s.up, shadow=False, z=4)
class Wash:                                         # his track: where the forepaws came down the swell ran on into the grass, a bowed comb pressed flat, a torn scrap in it
    G = (('..ggg....', '.gg.ggg..', '....g.ggg', '......ggg', '....ggg..'), ('...ggg...', '.ggg.ggg.', 'gg.g.g.gg', 'g..g.g..g'))
    def __init__(s, x, y, way, lv, scrap): s.x, s.y, s.way, s.lv, s.scrap, s.t = x, y, way, lv, scrap, 0
    def step(s): s.t += 1; return s.t < 34 + 34 * (s.lv - 2)
    def draw(s, sc):
        a, b = s.way; left = (34 + 34 * (s.lv - 2) - s.t) / 9; n = min(9, 3 + s.t, 9 * left); G = Wash.G[not a]; px = {((x - 4) * (a or 1), (y - 2) * (b or 1)): c for y, q in enumerate(G) for x, c in enumerate(q) if c != '.' and (x if a else 8 - 2 * abs(x - 4)) >= 9 - n}
        if s.scrap and left > .5: px.update({((x - 6) * (a or 1), y): c for (x, y), c in dyed(LAIN[0 if left > 3 else 1 if left > 1.5 else 2], s.lv).items()})
        sc.flat(Cell(px), s.x, s.y)
FWD = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))
def lip(me): a, b = me.at('nape'); return me.x + a + 3 * FWD[me.dir][0], me.y, -b + 7 + me.lift
def spray(me, n, vu=.7, lv=3):                      # hooks off the lip, they fall behind him
    if me.hidden: return
    x, y, u = lip(me); a, b = FWD[me.dir]; add(me.c, *(Bit('hook', x - a * (4 + 2 * j) + (0 if a else (-14, 14, -10)[j % 3]), y - 1, u + 1 - j, -a * random.uniform(.5, 1.1) + me.vx * .35, -b * .4, vu - .15 * j, .1, 14 + j * 2, me.coat, me=me) for j in range(n)))
def shred(c, x, y, up, n, way, power, lv=3): add(c, *(Bit('tuft', x + way * random.uniform(-8, 6), y + (j % 3 - 1) * 4, up + random.uniform(-3, 5), way * power * random.uniform(.45, 1.15), (j % 3 - 1) * .35, random.uniform(.6, 2.0), .2, lv=lv, me=c.me) for j in range(n)))
# ---- him in play
LAST = [k for k, n in enumerate((5, 5, 4, 4, 3, 3, 3, 3, 3, 4, 5, 6)) for _ in range(n)]
def live(me):
    c, M = me.c, me.mind; t = c.t; snap = t - M.get('snap', -99); snap = 0 if snap > 6 else 1 if snap > 3 else 2; add(c); g = t - M.get('gait', -99); run = min(11, int(12 * g / M.get('long', 14))) if g <= M.get('long', 14) else None
    if me.coat == 2:                                # one roll in 72 frames, or in the round he stands with this weapon
        q = t * 72 / M.get('round', 72) % 72 - 30; me.wave = (run if run is not None else min(11, 1 + int((q / 24) ** 1.4 * 11)) if me.calm and 0 <= q < 24 else 0, snap); return
    if run is not None: M['w'] = LAST.index(run)
    else: M['w'] = (M.get('w', 24) + (1 if me.calm and not any(abs(f.x - me.x) < 60 and not f.hidden for f in c.foes) else 1.5)) % 48
    if me.calm and int(M['w']) == 30 and t % 96 < 48: spray(me, 1, .5)
    me.wave = (LAST[int(M['w'])], snap)
def step(me, i, run):                               # one swell a stride, from the rump to the nape; the forepaws come down and throw its lip forward
    if i % 3: return
    M, t = me.mind, me.c.t; a, b = FWD[me.dir]; M['snap'] = t if run else t - 1
    if i == 0: M['gait'], M['long'], M['laid'] = t, 11 if run else 14, M.get('laid', 0) + 1
    if me.coat == 3 or i == 0: add(me.c, Wash(me.x + (10 if run else 6) * a + (0 if a else 5 - 10 * (i > 0)), me.y + 6 * b + (i > 0) * abs(a) * 2, FWD[me.dir], me.coat, i == 0 and (me.coat == 3 or run) and M['laid'] % 3 == 1))
    if run and i == 0: spray(me, 3 if me.coat == 3 else 1)
def smear(me, h, sw):                               # the claws tear the swell along: level 2 white with a tail in its colour, level 3 a body of it with a lit edge and hooks out of its back
    top = {q for q in sw if (q[0], q[1] - 1) not in sw}; X = -me.f; lit, shade, lip_ = COAT[me.coat].back
    if me.tone != 'Wyb' or type(me).ribbons is not Wolf.ribbons: return     # a weapon's own smear stays its own
    if me.coat == 2: return {q: dict(W='W', y=lit, b=shade)[c] for q, c in sw.items()}
    o = {q: 'W' if c == 'W' and q in top else dict(W=lip_, y=lit, b=shade)[c] for q, c in sw.items()}
    for x, y in top:
        if (x + y * 2) % 6 == 0:
            for j, (a, b) in enumerate(((0, 1), (1, 1), (0, 2), (1, 2), (2, 2), (2, 3), (3, 3))): o.setdefault((x + X * a, y - b), lip_ if j < 2 else lit)
    return o
def blow(me, foe, way, size):                       # the lip snaps over; a heavy blow tears tufts off it, forward over the foe
    c = me.c; M = me.mind; M['snap'] = c.t; x, y, u = lip(me); heavy = size > 1.3
    if M.get('torn') == c.t: return                 # one throw a blow, however many it hits
    M['torn'] = c.t
    if me.coat == 2 or heavy: shred(c, x + 6 * way, y, u - 4, (3 if heavy else 2) if me.coat == 2 else 5, way, 1.8 if me.coat == 2 else 2.6, me.coat)
    if me.coat == 3: spray(me, 2)
