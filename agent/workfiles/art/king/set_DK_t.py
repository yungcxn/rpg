# set_DK_t.py: under deep water: his feet go at their pace, cape, hair and crown are slow and late, and light from a surface nobody sees creeps over him
from parts2_q import *
NAME = 'under deep water'
LINE = 'He walks on the bottom of a lake, and there is no lake: his feet are quick, his cape and hair float up slowly and sink again when he stops.'
LEVELS = ('Cape and hair drift as in water.', 'Lines of light from the water above creep over him and the grass.',
    'His cape opens like ink in water, and the crown lifts off his hair a little and sinks back.')
CROWN = {1: '''
......kk......
.kk..kWyk..kk.
kWyk.kybk.kWyk
kybkkksukkkybk
ksokkssukkkouk
kssoossuuououk
kkoooouuuuuwkk
.kkkkkkkkkkkk.''', 2: '''
......kk......
.....kWyk.....
.kk..kybk..kk.
kWyk.ksuk.kWyk
kybkkksukkkybk
ksokksssukkouk
kssokssoukouuk
ksWbsssoWbouuk
kkbnooooubnwkk
.kkkkkkkkkkkk.''', 3: '''
......kk......
.....kWyk.....
....kWyybk....
.kk..kybk..kk.
kWyk.ksok.kWyk
kybkkksukkkybk
ksokWksukWkouk
kssoyssouyouuk
kssssssoooouuk
ksWbssWyooWbuk
kkbnosybuubnkk
.kkkkkkkkkkkk.'''}
SEA = dict(hair=dict(u='w', w='n'), face=dict(o='u', u='w'), cloth=dict(r='b', w='n', u='b'), tunic=dict(u='n', w='k', r='b'), leg=dict(u='n', w='k', r='n'), hand=dict(o='u', u='w', r='n'))
PAT = {1: 'bnbbnkbbbnkkbbnk', 2: 'bbnbbbnkbbbbnkkbbbnnk', 3: 'ybbnkbbbnkkbbbnkkbbnnk'}; LINING = 'bnkkkkkkkkkkkkkn'
def slow(t, ph=0.): return math.sin(TAU * (t / N - ph))                          # one long swing in 24, whatever the feet do
def hem(lv, t, walk, y1, ph=0.):
    if lv < 3: return lambda x: y1 + (1.2 if walk else .7) * math.sin(x * .55 + TAU * (t / N) + ph) - (.6 if walk else 0)
    return lambda x: y1 + (2.4 if walk else 1.3) * math.cos(x * TAU / 7 + .9 * slow(t) + ph)      # ink: long lobes with a gap between
def back(fr, lv, t, d, walk):                                                    # from the front and from behind: it stands off him while he walks, hangs when he stands
    k = {1: 0, 2: 1, 3: 2}[lv]; o = slow(t); e = .8 * slow(t, .2); top = -11 if d == 'up' else -10
    if walk: L = ((top, -5), (-8, -7 - k * .5 - .4 * o), (-5, -9 - k * .7 - .7 * o), (-2, -9 - k * .8 - e), (3, -8 - k - e)); y1 = -2 - (lv == 1) + (.8 * o if lv < 3 else 1)
    else: L = ((top, -5), (-8, -6 - k * .4), (-4, -7 - k * .7), (1, -7 - k * 1.15 - .5 * o)); y1 = (0, 1, 1)[lv - 1]
    R = tuple((y, -1 - x + (.8 * o if walk else 0)) for y, x in L); f = hem(lv, t, walk, y1); px = drape(top + fr.bob, 4, L, R, PAT[lv] if d == 'up' else LINING)
    px = hemcut(px, f)
    if d == 'down': px = {(x, y): 'b' if c == 'k' and y > f(x) - 1.4 else c for (x, y), c in px.items()}
    return px
def aside(fr, lv, t, walk):                                                      # from the side it trails behind him: the farther out, the later
    n = {1: 5, 2: 8, 3: 9}[lv] if walk else {1: 2, 2: 4, 3: 7}[lv]; o = slow(t); o2 = slow(t, .25)
    if not walk: return hemcut(drape(-10, 3, ((-10, -4), (-6, -5), (0, -5 - n - .6 * o)), ((-10, 0), (-6, -1), (1, 0)), PAT[lv][:11]), hem(lv, t, walk, 0 if lv < 3 else .5))
    q = 1.2 * o; e = 1.2 * o2                                                    # the cloth is lifted off his back like a sail that fills slowly; his legs are free under it
    L = ((-11, -3), (-9, -6 - n * .3), (-7, -7 - n * .55 - q * .3), (-4, -8 - n * .75 - q * .7), (-1, -7 - n * .8 - q - e * .3), (2, -6 - n * .8 - q - e * .6)); R = ((-11, 0), (-8, 0), (-6, -1), (-4, -3 - e * .3), (-1, -6 - e * .5), (2, -8 - e))
    px = drape(-10 + fr.bob, 2, L, R, PAT[lv][:13]); g = (lambda x: 0 - (x + 10) * .1 + 1.1 * math.sin(x * .7 + TAU * t / N)) if lv < 3 else (lambda x: .2 - (x + 10) * .1 + 2.1 * math.cos(x * TAU / 5 + 1 + slow(t)))
    return hemcut(px, lambda x: g(x) - 1.2 - .7 * o)
LOCKS = ('...kkkk\n..kwnwn\n.kwwnww\nkwnkwnw\nkwkkwwn\n.k..kkk', '..kkkkk\n.kwnwwn\nkwwwnww\n.kknwwn\n.kwwnkw\n..kkkkk', 'kk.kkkk\nkwkwnwn\n.kwwwnw\n..kwnww\n.kwwkwn\n..kkkkk')
def hair(fr, lv, t, walk):                                                       # his own hair, loose and light: it stands off the back of his head, rises and sinks as one mass
    g = LOCKS[round(1 + slow(t, .1)) if walk else round(.5 + .5 * slow(t, .1))]; o = rows(-10 + (not walk) + (lv == 1), -16, g); o = {p: c for p, c in o.items() if p[0] < -3}
    return move(mirror(o) if fr.dir == 'down' else o, 0, fr.bob)
def light(t, d, walk):                                                           # the net of light a moving surface throws down: near(x, y) is how far the next line is, in px
    gx, gy = {'down': (0, 1), 'up': (0, -1), 'right': (1, 0)}[d] if walk else (0, 0); w = TAU * t / N
    def v(x, y):
        X = TAU * x / 17 + gx * w; Y = TAU * y / 15 + gy * w
        return math.sin(X + .9 * math.sin(Y + w)) + math.sin(Y + 1.1 * math.sin(X - w))
    def near(x, y): c = v(x, y); return abs(c) / (.12 + math.hypot(v(x + .5, y) - v(x - .5, y), v(x, y + .5) - v(x, y - .5)))
    return near
LIT = dict(n='b', b='y', y='W', u='o', w='u', o='s', s='W')
def lit(px, f, lv): return {p: LIT.get(c, c) if f(*p) < (.42 if lv == 2 else .55) else c for p, c in px.items()}
def onground(f, lv, t):
    o = {}; rx, ry = (15, 7) if lv == 2 else (21, 10)
    for x in range(-rx, rx + 1):
        for y in range(-ry + 1, ry + 2):
            r = (x / rx) ** 2 + ((y - 1) / ry) ** 2; k = f(x, y * 1.4)
            if r < 1 and k < .62 * (1.1 - r * .7): o[x, y] = 's' if lv == 3 and r < .4 and k < .09 else 'l'
    return o
INK = ('nk..\n.kkn\n..k.', 'nkk.\n..nk\n.nk.', '.nk\nn..\n.nn', 'n..\n..n')
def wisps(t, d, walk):                                                           # ink that comes off the lobes, curls and thins out
    o = {}; vx, vy = SPEED[d] if walk else (0, 0)
    P = {'right': ((-15, -4), (-13, 0), (-16, -7)), 'up': ((-9, 2), (7, 2), (0, 3)), 'down': ((-13, -2), (11, -3), (-12, -6))}[d]
    for i, (x, y) in enumerate(P):
        L = 8 if walk else 16; a = (t + i * 8) % N
        if a < L: o.update(rows(round(x - vx * a * .18 + (0 if walk else (-1 if x < 0 else 1) * a * .3)), round(y - vy * a * .18 - a * .25), INK[a * 4 // L]))
    return clip(o)
def dress(fr, lv, t):
    if fr.dir == 'left': return flipped(dress(at(fr.act, 'right', t), lv, t))
    d, walk = fr.dir, fr.act == 'walk'; maps = {**SEA, 'cloth': dict(r='n', w='k', u='n')} if d == 'up' else {**SEA, **(dict(cloth=dict(r='n', w='k', u='n')) if lv == 1 else dict(tunic=dict(u='b', w='n', r='n')) if lv == 2 else dict(cloth=dict(r='b', w='n', u='b'), tunic=dict(u='n', w='k', r='n')))}; body, hd = split(him_in(fr, maps), fr)
    c = aside(fr, lv, t, walk) if d == 'right' else back(fr, lv, t, d, walk); h = hair(fr, lv, t, walk)
    lift = -round(max(0, slow(t, .1)) * (1.3 if walk else .9)) if lv == 3 else 0; cr = move(crowned(CROWN[lv], fr), 0, lift); f = light(t, d, walk)
    if lv > 1: c, body, hd, cr = lit(c, f, lv), lit(body, f, lv), {p: l if fr.part.get(p) == 'face' and l == 'W' else m for (p, m), l in zip(lit(hd, f, lv).items(), hd.values())}, lit(cr, lambda x, y: f(x, y) * 1.6, 2)
    c = inked(c)
    q = Look(body, c, {**hd, **h, **cr}) if d == 'down' else Look(body, {}, {**c, **hd, **h, **cr})
    seal(q); q.glow = wisps(t, d, walk) if lv == 3 else {}; q.ground = onground(f, lv, t) if lv > 1 else {}
    return q
