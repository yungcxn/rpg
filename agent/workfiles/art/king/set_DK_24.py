# set_DK_24.py: the bait: a pretty prince on the tongue of something that lies under the grass with its mouth open
from parts3_DK_24 import *
NAME = 'the bait'
LINE = 'The prince is the bait. Look at the grass round him.'
LEVELS = ('four blunt teeth stand in the grass round him; when he walks they swim along under it', 'half of a mouth has come up round him; his cape grows out of the ground, and the crown holds out a light', 'he stands on the tongue of the whole mouth; it wants to close and thinks better of it')
FLOATS = True
CROWN = {1: '''
.....WW.....
.s...sk...o.
Ws..Wso..Wsu
ssk.ssok.sou
Wsssssossoou
WsissssoioOu
ssssssooooou
.uuuuuuuuww.''', 2: '''
......WW......
.i....sk....i.
WsW..Wso...Wsu
.sok.Wsok.kso.
.Wss.ssok.sou.
.Wsssssosssou.
.WsiksesoikOu.
.ssssssoooosu.
..uuuuuuuuww..''', 3: '''
.......WW.......
.......sk.......
.i.....so.....i.
WsW...Wsok...Wsu
.sok.iWsoki..so.
.Wsk.sWsoos.ksu.
.Wsssssssooosou.
.WseississoieOu.
.WsiksssssokpOu.
.sssssssoooooou.
..uuuuuuuuuuww..'''}
CROWN = {k: v.replace('O', 'o') for k, v in CROWN.items()}
def lure(level, fr, t, k):                            # the middle point of the crown grows on, bends over and holds out a light, like the fish of the deep sea
    if level == 1: return {}, {}
    n, q = (9, 13)[level - 2], {}; top = (-24, -26)[level - 2]; w = .9 * wave(t, 1 if fr.act == 'idle' else 4, -.1); m = -1 if fr.dir == 'up' else 1
    P = [(0, 0), (1, -4), (6, -6 - level + k), (10, -4 + 2 * k), (11, -1 + 2 * k)] if level == 3 else [(0, 0), (1, -2), (4, -4), (7, -3 + k), (8, -1 + k)]
    for s in range(41):
        u = s / 10; x = curve([(i, p[0]) for i, p in enumerate(P)], u); y = curve([(i, p[1]) for i, p in enumerate(P)], u)
        q[round(m * (x + w * u / 4)) - (m < 0), round(y)] = 's' if u < 2.4 else 'o'
    x, y = round(m * (P[-1][0] + w)) - (m < 0), round(P[-1][1]) + 1; hot = t % 12 in (4, 5, 6)
    drop = rows(x - 1, y, '.s. sWs WWe seo .i.' if level == 3 else '.s. sWe Wso .i.')
    b = fr.bob + top; dx = -(fr.dir == 'right'); q = move(over(ringed(over(q, drop)), {}), dx, b)
    return q, (move(rows(x - 1, y, '.W. WWW WWW sWs .s.' if level == 3 else '.W. WWW sWs .s.'), dx, b) if hot else {})
FACE = dict(o='e', u='o', w='u'); HAIR = dict(w='u', u='o', o='e')
COAT = '..ssWWeWWoo.. .WsWWeeWWsoy. WWkWWssWWkWy. WykWWsoWWkWy. WykiWssWykyy. WykWiesyykyb. WykWWiieykyb. sokWWsoiikso. eokWWssyykeo. .kkWykkWykk..'.replace('. ', ' ').rstrip('.')
BACKC = [(0, 0, 'e'), (.08, .06, 'W'), (.14, .12, 'e'), (.28, .24, 'i'), (.36, .3, 'e'), (.52, .48, 'i'), (.6, .56, 'e'), (.72, .7, 'i'), (.86, .84, 'p')]
def tooth(x, y, w, h, lean, k, dark=0):               # a blunt tooth out of the gum at x, y: w wide, h high; k 1: a back tooth with two humps
    o = {}
    for j in range(h):
        m = round(x + lean * (j / 7) ** 1.6); a, b = m - w // 2, m - w // 2 + w - 1; top = h - 1 - j
        if top == 0: a += 1; b -= 1
        if j == 0 and w > 4: a += 1; b -= 1
        for i in range(a, b + 1):
            if top == 0 and k and i == a + (b - a) // 2: continue
            o[i, y - j] = 'W' if i < b - 1 and not dark else 'y' if i < b or dark < 1 else 'b'
            if j == 1 and h > 4: o[i, y - j] = 's' if i < b - 1 else 'o'
            if j == 0: o[i, y] = 'i' if i < b - 1 else 'p'
            if top <= 1 and k and i in (a + (b - a) // 2, a + (b - a) // 2 + 1) and top == 1: o[i, y - j] = 'y'
    return ringed(o)
RX, RY, CY = 21, 9, 1                                  # the mouth on the ground: half its width, half its depth, its middle
FAR = [(-19, 4, 5, 0), (-14, 6, 7, 1), (-8, 5, 8, 0), (-2, 5, 8, 0), (4, 5, 8, 0), (10, 6, 8, 1), (16, 5, 6, 1)]      # x, wide, high, humps
NEAR = [(-15, 5, 5, 1), (-10, 6, 6, 1), (-4, 5, 7, 0), (2, 5, 6, 0), (8, 5, 7, 0), (14, 6, 5, 1)]
FOUR = [(-18, -3, 6, 8, 1), (15, -8, 5, 7, 0), (-10, 11, 5, 6, 0), (15, 7, 6, 8, 1)]
def arc(x, up): return CY + (-1 if up else 1) * RY * math.sqrt(max(0, 1 - (x / (RX + 1)) ** 2))
def gum(x, y, w):                                     # the flesh a tooth stands in: higher at both its sides, torn into the grass
    a = x - w // 2; o = {}
    for i in range(-2, w + 2):
        z = 2 if i in (-1, w) else 1 if i in (-2, w + 1) else 0 if i % 3 else 1
        for j in range(-z + 1, 2 if -1 <= i <= w else 1): o[a + i, y + j] = 'e' if j == 1 - z and i < w // 2 else 'i' if i < w - 1 and j < 1 else 'p' if j < 1 else 'w'
    for i, h in ((1, 1), (w // 2, 2), (w - 1, 1)): o.update({(a + i, y + 1 + j): 'w' for j in range(1, h)})
    return ringed(o)
def mound(x, y, w, k=0):                              # torn earth round a tooth that comes through the grass
    o = {}; a = x - w // 2
    for i in range(-2, w + 2):
        z = (1, 2, 1, 0)[i % 4] if i in (-1, 0, w - 1, w) else 0
        for j in range(-z, 2 if 0 <= i < w else 1): o[a + i, y + j] = 'u' if j == -z and i < w - 1 else 'w'
    return ringed(o)
def want(fr, t):                                      # 0 open .. 1 as far as it dares: slow up, a tremble, quickly back
    return keyed(t, (0, 0), (6, 0), (13, 1), (16, .8), (18, 0))
def tips(fr, t, spots, high=4):                       # walking: only the ends of the teeth cut the grass, each with a wave of earth
    o = {}
    for n, (x, y, w, h, k) in sorted(enumerate(spots), key=lambda s: s[1][1]):
        z = high + round(1.2 * math.sin(2 * math.pi * (t / 6 + n * .37)))
        a = tooth(x, y, w, h, 0, k); a = {(i, j + h - z): c for (i, j), c in a.items() if j + h - z <= y}
        o = over(o, a, mound(x, y, w))
    return o
CLOD = ('.uu. uuww .ww.', '.u.. uww. ....', '..u. .uww ..w.')
def wake(fr, t, r):                                   # the earth it pushes up before it: clods jump, turn over and fall back
    dx, dy = {'down': (0, 1), 'up': (0, -1), 'right': (1, 0)}[fr.dir]; o = {}
    for n, a in enumerate((-1.1, -.55, 0, .55, 1.1)):
        g = ((t + n * 5) % 6) / 6; z = 4 * math.sin(math.pi * g)
        x = dx * (r + 1 + 4 * g) * math.cos(a) + (0 if dx else (r - 2) * math.sin(a)); y = CY + dy * (RY + 1 + 4 * g) * math.cos(a) + (0 if dy else (RY + 1) * math.sin(a)) - z
        o.update(move(ringed(rows(-2, -1, CLOD[(n + int(g * 3)) % 3])), round(x), round(y)))
    return o
def here(x, y): return .62 * x + 1.5 * (y - CY) > 1 - (x * 5 + y * 3) % 4      # the half of the mouth that is out of the ground at level 2
def maw(level, t, k):                                 # (behind him, before him)
    o, f = {}, {}
    for x in range(-RX - 3, RX + 4):
        for y in range(CY - RY - 4, CY + RY + 5):
            q = (x / RX) ** 2 + ((y - CY) / RY) ** 2; z = (x / (RX + 2.6)) ** 2 + ((y - CY) / (RY + 2.8)) ** 2
            if z <= 1:
                if q > 1: c = 'u' if (x < -4 and y < CY or y > CY) and (x * 3 + y) % 7 < 4 and z > .86 else 'w'
                else: c = 'w' if y - CY < -RY * math.sqrt(max(0, 1 - (x / RX) ** 2)) + 3 else 'k'
                if q > 1 and z < .9 - .06 * ((x * 5) % 3): c = 'p' if x > 9 or y > CY and x > 2 else 'e' if x < -9 and y < CY + 3 and (x + y) % 5 else 'i'
                if level == 3 or here(x, y): o[x, y] = c
    o = ringed(o); r = round(4 * k)
    for x, w, h, m in [f for f in FAR if level == 3 or f[0] > 9]: o = over(o, tooth(x, round(arc(x, True)), w, h + r, -x / 9 * (1 + 1.4 * k), m, abs(x) < 7))
    for x, w, h, m in [f for f in FAR if level == 3 or f[0] > 9]:       # the gum goes up between the roots
        y = round(arc(x, True)); o.update({(x - w // 2 - 1, y): 'i', (x - w // 2 - 1, y - 1): 'e'})
        for i in range(-3, 4):
            if (x + i, y + 1) in o: o[x + i, y + 1] = 'i' if i % 3 else 'p'
    if level > 1:
        for x, w, h, m in NEAR[0 if level == 3 else 1:]: f = over(f, tooth(x, round(arc(x, False)), w, h + r // 2, -x / 9 * (1 + 1.2 * k), m))
        for x in range(-RX, RX + 1):
            y = round(arc(x, False)) 
            if y > CY + 3 and (level == 3 or here(x, y)):
                for j in range(3): f[x, y + j] = ('e' if x < 3 and x % 6 < 3 else 'i' if x < 12 else 'p') if j == 0 else 'i' if j == 1 and x % 6 == 0 and x < 14 else 'u' if j == 1 and x % 6 in (2, 3) else 'w'
                f[x, y + 3] = 'k'
    return o, f
def tongue(t, k):
    o = {}
    for y in range(-6, 9):
        w = curve([(-6, 5), (-1, 8), (4, 9), (7, 6.5), (8, 4)], y); s = .8 * wave(t, 1, -y * .04)
        for x in range(round(-w + s), round(w + s)):
            u = (x - s + w) / (2 * w); o[x, y - round(k)] = 'e' if u < .3 else 'i' if u < .78 else 'p'
            if y > -2 and x == round(s) - 0: o[x, y - round(k)] = 'p'
            if y == 7 and u < .5: o[x, y - round(k)] = 'W' if u > .2 and u < .4 else 'e'
    return ringed(o)
FLY = ('WW.WW .eke. .y.y.', '..W.. ..eW. ..k..')
def fly(t, fr, level):                                # it comes for the light, and thinks better of it as well
    if fr.act == 'walk': x, y = -13 + 4 * wave(t, 1), -22 + 3 * wave(t, 2, .2)
    else: x = keyed(t, (0, 26), (7, 19), (13, 16), (16, 18), (20, 28)); y = keyed(t, (0, -30), (7, -27), (13, -22), (16, -30), (20, -36)) + (t % 2)
    return rows(round(x), round(y), FLY[t % 2])
def cape(fr, t, level):
    d, walk = fr.dir, fr.act == 'walk'; sw = hang(fr, t, 1.8, .5); L = level - 1
    if d == 'right':
        end = (-9, -11, -12)[L]; c = cloth([(-10, -5, 0), (-6, -6, -1), (0, end, -2)], folds(BACKC), lambda v: -abs(sw(v)) - 1.5 * v * walk, fr.bob)
    else: c = cloth([(-10, -6, 5), (-6, -8 - (L > 0), 7 + (L > 0)), (1, -9 - 2 * L, 8 + 2 * L)], folds(BACKC), sw, fr.bob)
    return ringed(hemmed(tongues(c, fingers(t, walk, (-13, -4, 2), (-4, 4, 1), (4, 13, 2))), 'so', 1 + (level == 3)))
def stalk(fr, t):                                     # the end of the cape: twisted to a cord that goes down into the throat
    pts = [(-6, -3), (-11, 3), (-3, 4), (5, 1)] if fr.dir != 'up' else [(6, 0), (0, 4), (6, 4), (11, 0)]; o = {}
    for n in range(43):
        x, y = (curve([(i, p[a]) for i, p in enumerate(pts)], n / 14) for a in (0, 1)); y += .8 * wave(t, 1, -n / 40)
        for j in range(4 if n < 16 else 3): o[round(x), round(y) + j] = 'p' if j == (3 if n < 16 else 2) or n % 8 > 6 else 'e' if j == 0 else 'i'
    return ringed(o)
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; up, side = d == 'up', d == 'right'; k = 0 if walk else want(fr, t)
    behind, front, glow, ground = {}, {}, {}, {}
    him = him_in(fr, {'hair': HAIR, 'face': FACE, 'ink': {}}); legs = dimmed(feet(fr, -3), dict(u='o', w='u', r='u', h='o'))
    hd = {p: him[p] for p in headpx(fr) if p[1] >= -17 + b}; hd.update(eyes(fr))
    c = cape(fr, t, level); cr = atop(CROWN[level], fr, t)
    if side:
        trunk = move(ringed(grid('..Wse. .WWyy. .WsWyy .WWsyy .WWyyy .yWWyy .yWyyy ..yWy.', -4, -3)), 0, b)
        body = over(legs, trunk, c, sidearm(fr, t, 'WWy', 'eo'), hd, cr)
    elif up: body = over(legs, move(ringed(grid(COAT, -6, -1)), 0, b), c, hd, cr)
    else: body = over(c, legs, ringed(suit(COAT, -6, -10, fr, t)), hd, cr)
    if walk:
        spots = FOUR if level == 1 else [(x, round(arc(x, True)), w, h, m) for x, w, h, m in FAR if abs(x) > 6 and (level == 3 or x > 9)] + [(x, round(arc(x, False)), w, h, m) for x, w, h, m in NEAR[0 if level == 3 else 1:]]
        a = tips(fr, t, [s for s in spots if s[1] < 0]); f = tips(fr, t, [s for s in spots if s[1] >= 0]); behind, front = a, f
        if level > 1: front = over(front, wake(fr, t, RX))
    elif level == 1:
        T = [(x, y, w, h + round((1 + (n % 2)) * k), -math.copysign(2.4 + 1.3 * k, x), m) for n, (x, y, w, h, m) in enumerate(FOUR)]
        for x, y, w, h, l, m in sorted(T, key=lambda s: s[1]):
            q = over(tooth(x, y, w, h, l, m), gum(x, y, w))
            if y < 0: behind = over(behind, q)
            else: front = over(front, q)
        for a, (x, y) in ((9, (-14, -4)), (12, (12, 6))): front.update(ringed(fall(t, a, 5, x, y - 5, -.5 if x > 0 else .5, y + 3, (*CLOD[:2], '.... uww. ....'), 4)))
    else:
        behind, front = maw(level, t, k)
        if level == 3: behind = over(behind, tongue(t, k))
        else: behind = over(behind, stalk(fr, t))
    q, hot = lure(level, fr, t, k); front = over(front, q); glow = over(hot, fly(t, fr, level)) if level > 1 else {}
    return done(Look(body, behind, front, glow, ground))
dress = turned(dress)
