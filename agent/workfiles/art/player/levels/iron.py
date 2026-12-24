# iron.py: Bridge Iron, plates he beats out of the old bridge: riveted slabs with the worn road stripe, rigid, each rides on him with a beat of weight
from him import *
CYCLE = ('down', 'left', 'up', 'right')
def lit(px):                                         # black iron, brown where the day falls on it: a thin blue light on the upper edge, rust in the lower one, the far side ink
    out = dict(px); L, R = min(x for x, _ in px), max(x for x, _ in px); T, B = min(y for _, y in px), max(y for _, y in px); at = lambda x, y: px.get((x, y), 'k')
    for (x, y), c in px.items():
        if c != 'n': continue
        if at(x, y - 1) == 'k' and x - L < (R - L) * .7: out[x, y] = 'b'
        elif at(x, y + 1) == 'k' and y > (T + B) / 2: out[x, y] = 'u' if (x * 5 + y * 3) % 7 < 3 else 'w'
        elif (x - L + .5) / (R - L) + (y - T + .5) / (B - T) > 1.12: out[x, y] = 'k'
        else: out[x, y] = 'w'
    return out
def plate(x0, y0, text): return {(x0 + i, y0 + j): c for j, r in enumerate(text.split()) for i, c in enumerate(r) if c != '.'}
def stamp(x0, y0, text): return lit(plate(x0, y0, text))
def other(x0, y0, text): return lit({(-1 - x, y): c for (x, y), c in plate(x0, y0, text).items()})      # the same plate seen from behind him
# his right shoulder, the big slab: by side seen and level, from the neck. n iron, y rivet, s u the road's stripe. at 5 a girder's end, torn, laid out and back
S2 = -11, -1, """.....kkkk ...kknnnk ..knnnnnk .knnnnnnk knnnnnnnk knynnnynk kknnnnnkk .kkkkkkk."""
S3 = -13, -2, """.......kkk. .....kknnsk ....knnnssk ...knnnssnk ..knnsssnnk .knnssunnnk knnssnnnynk knynnnnkkkk kkkkkkkkknk. .knnnnnnnk. .kkkkkkkkk."""
S5 = -13, -2, """.kkkk......... kkunnkk.kkkk.. kunnnnkkknnsk. kkunnnnnnnssk. .kunnnnnnssnnk .kknnnnnsssnnk ..knnnnsssnnk. .kknnssunnnyk. .knnssnnnnkkk. .kkkkkkkkkkk.. ..knynnnynk... ...kkkkkkk...."""
SLAB = dict(down={2: stamp(*S2), 3: stamp(*S3), 5: stamp(*S5)}, up={2: other(*S2), 3: other(*S3), 5: other(*S5)},
    right={2: stamp(-3, 0, """....kkkkk.. ..kknnnnnk. .knnnnnnnnk knnnnnnnnnnk knnnnnnnnnnk kynnnnnnnnyk kknnnnnnnnkk .kkkkkkkkkk."""),
           3: stamp(-3, 0, """....kkkkk.. ..kknnnssk. .knnnnnssnk knnnnnssnnk knnnnssnnnk kynnnusnnyk kkkkkkkkkkk .knnnssnnk. ..kkkkkkkk."""), 4: stamp(-4, -1, """...kkkkkk.. ..knnnssnk. .knnnnssnnk knnnnssnnnk knnnnssnnnk kynnnusnnyk kkkkkkkkkkk .knnnssnnk. .kynnusnyk. ..kkkkkkkk."""),
           5: stamp(-9, -3, """.kkkk.......... kkunnkk........ kunnnnnkkkk.... kkunnnnnnnkkkk. .kkunnnnnnnssk. ..kunnnnnnssnnk .kknnnnnnssnnnk .kynnnnnsssnnyk .kkkkkkkkkkkkkk ...knnnnssunnk. ...kynnnssnnyk. ....kkkkkkkkk..""")},
    left={2: stamp(-10, 0, """..kkkkk.. .knnnnnk. knnnnnnnk knnnnnnnk kynnnnnyk .knnnnnk. ..kkkkk.."""), 3: stamp(-11, 0, """..kkkkkkk. .knnnnssnk knnnnssnnk knnnnssnnk kynnnusnyk kkkkkkkkkk .knnnssnk. ..kkkkkk.."""),
          4: stamp(-11, 0, """..kkkkkkk .knssnnnk knssnnnnk knssnnnnk kyssnnnnk kkkkkkkkk .kusnnnk. ..kkkkkk."""),
          5: {**stamp(-11, 0, """..kkkkkkk .knssnnnk knssnnnnk knssnnnnk kyssnnnnk kkkkkkkkk .kusnnnk. ..kkkkkk."""), **stamp(-3, -3, """........kkkk ......kknnuk ....kknnnnuk ..kknnnnnukk .knnnnnnnkk. knnnnnnnkk.. kkkkkkkkk...""")}})
# his left shoulder, a low bent plate that hangs down the arm: from level 4
L4 = 4, 0, """kkkk... knnnkk. knnnnnk kynnnnk knwnnnk .kknnnk ...knnk ....kkk"""
L5 = 4, -1, """kkkkk... knnnnkk. knnnnnnk kynnnnnk kkkkkkkk .knnnynk ..kkkkkk"""
LOW = dict(down={4: stamp(*L4), 5: stamp(*L5)}, up={4: other(*L4), 5: other(*L5)},
    right={4: stamp(3, 1, """kkkk.. knnkk. knnnnk knnnnk kkkkkk"""), 5: stamp(3, 0, """kkkkk.. knnnkk. knnnnnk knnnnnk kkkkkkk .knnnk. .kkkkk.""")},
    left={4: stamp(-5, 0, """..kkkkk.. .knnnnnk. knnnnnnnk knnnnnnnk kynnnnnyk kknnnnnkk .kkkkkkk."""), 5: stamp(-6, 0, """..kkkkkkk.. .knnnnnnnk. knnnnnnnnnk knnnnnnnnnk kynnnnnnnyk kkkkkkkkkkk .knnnnnnnk. .kynnnnnyk. ..kkkkkkk..""")})
NECK = dict(down={3: stamp(-6, 2, """knnnnnnnnnnk .knynnnnynk. ..kkknnkkk.. .....kk....."""), 4: lit(plate(-6, 1, """krrrrrrrrrwk knkrrrrrwknk knnkkkkkknnk knnynnnnynnk knnnnnnnnnnk .knnnnnnnnk. ..kkkkkkkk.."""))},
    right={3: stamp(-1, 1, """kkkkkk knnnnk .kkkkk"""), 4: stamp(2, 1, """kwwbbk.. kwwwwbk. kwwwwwbk kwwwwwwk kwwwwuwk .kwwuukk .kkkkkk.""")},
    left={3: stamp(-5, 1, """kkkkkkk knnnnnk kkkkkk."""), 4: stamp(-7, 1, """.knnnnnk knnnnnnk knnnnnnk knynnnnk knnnnnnk .knnnnnk .kkkkkkk""")},
    up={3: stamp(-6, 0, """.knnnnnnnnnk knnynnnnnynk .kkkkkkkkkk."""), 4: stamp(-6, 0, """.knnnnnnnnnk knnnnssnnnnk knnnnssnnnnk .knynusnnynk .knwnnsnnwnk ..kknnnnkkk. ....kkkk...."""),
        5: stamp(-6, 0, """.knnnnnnnnnk knnnnssnnnnk knynnssnnynk knwnnusnnwnk knnnnnsnnnnk .knnnnnnnnk. ...kkkkkk... ............""")})
GLOVE = dict(down=stamp(-3, -4, """.kkkk knnnk knnnk kynnk .kkkk"""), up=stamp(-1, -4, """kkkk. knnnk knnnk knnyk kkkk."""), left=stamp(-2, -4, """.kkkk. knnnnk knnnnk kynnnk .kkkk."""))
STRAP = dict(down=plate(-4, 2, 'kw...... .kyk.... ..kwk... ...kwwk. ....kkwk'), left=plate(-4, 3, 'kkkkkkk nnynnnn kkkkkkk'), right=plate(4, 4, 'kkk wwy kkk'), up=plate(-6, 1, '......kk ....kkww ..kkwwkk kkwykk.. kwkk....'))
SCRAP = [stamp(0, 0, """..kkkk .knnnk knnnnk knynnk knnkkk kkk..."""), stamp(0, 0, """kkkkk.. knnnnk. knnnnnk knnnynk kkknnnk ..kkkkk""")]      # what flies in at 5
def pick(table, level):
    k = [l for l in table if l <= level]; return table[max(k)] if k else {}
def tilted(px, t, pivot=0):                          # a plate turns as one piece: each column a step lower the further out it lies
    return {(x, y + round((x - pivot) * t)): c for (x, y), c in px.items()} if t else px
def moved(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def root(fr):                                        # the middle of his neck and the side he truly shows
    side = CYCLE[(CYCLE.index(fr.dir) + fr.i) % 4] if fr.act == 'spin' else fr.dir; eyes = [q for q, c in fr.px.items() if c == 'W']
    if side == 'down' and eyes: return round(sum(x for x, _ in eyes) / len(eyes) + .5), max(y for _, y in eyes) + 2, side
    if side in ('right', 'left') and eyes: x, y = eyes[0]; return (x - 6 if side == 'right' else x + 6), y + 3, side
    return round((fr.head[0] + fr.head[1]) / 2), fr.neck[1], side
class Weight:                                        # a plate's own mind: it stays behind, comes down late, knocks once and lies still
    def __init__(s, k, d, far): s.far = far; s.k, s.d, s.y, s.v, s.a, s.w, s.last = k, d, 0, 0, 0, 0, None
    def tick(s, y, push):
        if s.last is not None: s.y = max(-s.far, min(s.far, s.y - (y - s.last)))
        s.last = y; s.v = (s.v - s.y * s.k) * s.d; s.y += s.v; s.w = (s.w - s.a * s.k + push) * s.d; s.a = max(-1, min(1, s.a + s.w)); return s
def turned(px, k):                                   # quarter turns, the light laid on again
    q = {p: 'n' if c in 'bwu' else c for p, c in px.items()}
    for _ in range(k % 4): q = {(-y, x): c for (x, y), c in q.items()}
    x0, y0 = (round((min(a) + max(a)) / 2) for a in zip(*q)); return lit({(x - x0, y - y0): c for (x, y), c in q.items()})
def dress(h, fr, level):
    m = h.mem; nx, ny, side = root(fr); W = m.setdefault('w', [Weight(.3, .66, 1.6), Weight(.5, .5, .9)])
    if m.get('at') != h.t:
        ax = h.vx - m.get('vx', h.vx); m['vx'] = h.vx; m['at'] = h.t; m['new'] = True; breath = -.8 if fr.act == 'idle' and fr.i else 0
        for q, k in zip(W, (.09, .06)): q.tick(ny - h.lift + breath, max(-.4, min(.4, -ax * k)))
    if fr.roll: return tumble(h, fr, level)
    body = dict(fr.px); head = {q for q, a in fr.part.items() if a in ('hair', 'face')}; rim = lambda pts: {(x + a, y + b) for x, y in pts for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if fr.px.get((x + a, y + b)) == 'k'}
    head |= {q for q in rim(head) if q[1] < ny}; hand = {q for q, a in fr.part.items() if a == 'hand'}; hand |= rim(hand); front, behind = {}, {}
    def lay(px, w=None, out=1, under=False):
        if w: px = ink(tilted(moved(px, 0, round(w.y)), round(w.a * 5) / 24 * out))
        (behind if under else front).update(moved(px, nx, ny))
    s, l = W; rags(h, fr, level, side, nx, ny, body, behind, front)
    if level == 2 and side != 'left': lay(STRAP[side])
    if level >= 3: lay(pick(NECK[side], level))
    if level >= 5:
        band(fr, body, side)
        for q, a in fr.part.items():
            if a == 'leg' and body.get(q) in ('u', 'o'): body[q] = 'w'
    if level >= 4: lay(pick(LOW[side], level), l, 1, side == 'right')
    if level >= 3 and side in GLOVE: glove(level, fr, side, nx, ny, front)
    lay(pick(SLAB[side], level), s, -1 if side in ('down', 'left') else 1, side == 'left' and level > 3)
    return Look(body, behind, {q: c for q, c in front.items() if q not in head and q not in hand})
def glove(level, fr, side, nx, ny, front):
    want = 1 if side == 'down' else -1; H = [q for q in fr.hands if (q[0] - nx) * want > 0 and q[1] > ny - 3]
    x, y = (max(H, key=lambda q: q[0] * want)) if H else {'down': (nx + 6, ny + 7), 'up': (nx - 7, ny + 7), 'left': (nx - 2, ny + 7)}[side]
    if not H: return
    front.update(moved(GLOVE[side], x, y - 1))
def band(fr, body, side):                            # a strip of iron round his brow, over the hair, never on his face
    eyes = [y for (x, y), c in fr.px.items() if c == 'W']; face = [y for (x, y), a in fr.part.items() if a == 'face']; y = max(eyes) - (4 if side == 'down' else 3) if eyes else min(face) - 1 if face and side == 'down' else fr.neck[1] - 6
    strip(body, [(x, y) for x in sorted(x for (x, b), a in fr.part.items() if b == y and a in ('hair', 'face'))])
def strip(body, row):
    for i, q in enumerate(row): body[q] = 'b' if i < 4 else 'y' if i == len(row) // 2 + 1 else 'n'
# the cape: at 4 slit up the middle, two halves that swing by themselves; at 5 rags. root across and down from the neck, joints, width
TAILS = {3: dict(right=((-2, 2, 5, 5),), left=((1, 2, 5, 5),)),
    4: dict(down=((-6, 4, 4, 4), (6, 4, 4, 4)), right=((-4, 3, 5, 4), (-1, 4, 4, 4)), left=((3, 3, 5, 4), (0, 4, 4, 4)), up=((-5, 4, 4, 5), (3, 4, 4, 5))),
    5: dict(down=((-9, 4, 4, 5), (-5, 5, 3, 3), (6, 5, 3, 3), (9, 4, 4, 4)), right=((-6, 2, 6, 6), (-3, 4, 4, 4), (0, 6, 3, 3)), left=((5, 1, 6, 5), (2, 4, 4, 3), (-1, 6, 3, 3)), up=((-7, 3, 4, 5), (-3, 4, 4, 4), (2, 4, 4, 4), (6, 3, 5, 5)))}
def rags(h, fr, level, side, nx, ny, body, behind, front):
    if level < 3 or level == 3 and side in ('down', 'up'): return
    if h.mem.get('side') != side: h.mem['tails'] = None; h.mem['side'] = side
    T = TAILS[level][side]; C = h.mem.get('tails') or [Chain(n, 2.0, .34, (0, 0), .74) for x, _, n, _ in T]; h.mem['tails'] = C; new = h.mem.pop('new', False)
    if C[0].p is None: new = 8
    for _ in range(int(new)):
        for i, (c, (x, y, n, w)) in enumerate(zip(C, T)): c.tick(h.x + nx + x, h.y + ny + y - h.lift, h.t + i * 11, (-h.vx * .16, -h.vy * .12), h.y - 1)
    cut = ny + (5 if level == 5 else 6)
    if side == 'up':
        for (x, y), c in list(body.items()):
            if y >= cut and c in 'ri' and fr.part.get((x, y)) == 'cloth': body[x, y] = 'w'
    every = {}
    for i, (c, (x, y, n, w)) in enumerate(zip(C, T)):
        torn = lambda k, w=w, i=i: w - (1 if k > .5 else 0) - ((1 if k > .65 else 0) + (1 if k > .85 else 0) if level == 5 else 0) - (.8 if level == 5 and i % 2 and k > .3 else 0)
        every.update(c.px(h.x, h.y - h.lift, torn, lambda k, a: 'w' if a > .6 and k > .2 else 'r'))
    for q in every:                                  # where a tail leaves the cape: a fold, no line
        if side != 'up' and body.get(q) == 'k' and fr.part.get(q) == 'ink' and any(fr.part.get((q[0] + a, q[1])) == 'cloth' for a in (1, -1)): body[q] = 'w'
    (front if side == 'up' else behind).update(ink(every))
# in the roll: how far he is turned and where the slab rides, frame by frame, from his own strips
BALL = {4: SLAB['right'][3], 5: stamp(-5, 0, """.kkk......... kunnkkkkkkk.. kunnnnnnsssk. .kunnnnnsssnk .knnnnnnssnnk kynnnnnsssnyk kkkkkkkkkkkkk .knnnnssunnk. ..kkkkkkkkk..""")}
BROW = {1: [(x, -15) for x in range(-4, 6)], 2: [(3, y) for y in range(-9, -1)], 3: [(x, -5) for x in range(-5, 4)], 4: [(-3, y) for y in range(-10, -2)], 5: [(x, -10) for x in range(-6, 4)], 6: [(x, -15) for x in range(-4, 6)]}
def side_on(px, rows, over):                         # rolling toward or from the view: the slab beside him foreshortened, head over heels with him
    top, low = min(y for _, y in px), max(y for _, y in px); h = low - top; out = {}
    for y in range(rows):
        v = top + round((rows - 1 - y if over else y) * h / (rows - 1))
        for (x, b), c in px.items():
            if b == v: out[x, y] = 'n' if c in 'bwu' else c
    return ink(lit(out))
def tumble(h, fr, level):
    d = 'right' if fr.dir in ('right', 'left') else fr.dir; i = fr.i - 1; mirror = fr.dir == 'left'; body = dict(fr.px); front, behind = {}, {}
    if d == 'right':
        big = BALL.get(level) or SLAB['right'][level]
        q, x, y = ((0, -3, -6), (1, -3, -8), (2, 4, -11), (3, 4, -7), (0, -3, -5), (0, -3, -6), (0, -2, -6))[i]; px = moved(turned(big, q), x, y)
        if level >= 4: a, b = ((-1, 5), (-5, 0), (0, -5), (5, 0), (-1, 5), (-1, 5), (-1, 5))[i]; front.update(moved(turned(LOW['right'][4], q), x + a, min(-3, y + b)))
        front.update(px)
        if level >= 5 and i < 6: over = {}; strip(over, [p for p in BROW[i + 1] if p not in px and fr.px.get(p, 'k') not in 'krip']); front.update(over)
        elif level >= 5: band(fr, body, 'right')
        if mirror: front = lit({(-1 - x, y): 'n' if c in 'bwu' else c for (x, y), c in front.items()})
    else:
        y, t = (((-8, 9), (-9, 7), (-7, 9), (-5, 8), (-4, 6), (-5, 8), (-7, 9)) if d == 'down' else ((-9, 8), (-9, 7), (-8, 8), (-6, 9), (-7, 8), (-5, 7), (-8, 9)))[i]
        over = i in ((1, 2, 3) if d == 'down' else (3, 4)); behind.update(moved(side_on(pick(SLAB[d], level), t, over), 3 if d == 'down' else -3, y - t // 2))
        if level >= 4: behind.update(moved(side_on(pick(LOW[d], level), t - 1, over), -2 if d == 'down' else 2, y + 1 - t // 2))
    if level >= 3:
        r = [p for p, c in fr.px.items() if c == 'r'] or [(0, -5)]; x, y = (round(sum(v) / len(r)) for v in zip(*r)); n = level - 2
        if h.mem.get('side') != 'roll': h.mem['tails'] = [Chain(5, 2.0, .2) for _ in range(n)]; h.mem['side'] = 'roll'; h.mem['new'] = True
        cape = {}
        for j, c in enumerate(h.mem['tails']):
            if h.mem.get('new'): c.tick(h.x + x + (j - (n - 1) / 2) * 3, h.y + y - h.lift, h.t + j * 9, (-h.vx * .1, -h.vy * .1 - .1), h.y - 1)
            cape.update(ink(c.px(h.x, h.y - h.lift, lambda k: 4 - 2 * k, lambda k, a: 'w' if a > .6 else 'r')))
        behind = {**cape, **behind}; h.mem.pop('new', None)
    return Look(body, behind, front)
# what he sheds: small drawn lumps with a dark side, they fly, fall, lie and sink into the grass within 15 frames
LUMP = dict(clod=('.uw|uwk', 'uu.|wwk|.k.', '.u.|uwk'), rust=('uu.|.wk', '.u|uw|k.', 'uw|wk'), thread=('rr.|.rw', 'r.|rw|.w', '.rr|rw.'), turf=('g.g|gg.|.wk', '.g.|ggg|.k.'), iron=('yb.|.nk', 'bbn|..k', '.b|yn|k.'), paint=('ss.|.su', '.s|su'))
LUMP = {n: [{(x, y): c for y, r in enumerate(t.split('|')) for x, c in enumerate(r) if c != '.'} for t in T] for n, T in LUMP.items()}
def lumps(c, kind, x, y, up, n, power=1.2, way=None, wide=110, lift=1.5, g=.2, drag=1.0, sway=0, rest=15):
    for i in range(n):
        a = math.radians((way or 0) + ((i + .5) / n - .5) * (360 if way is None else wide) + random.uniform(-9, 9)); v = power * random.uniform(.6, 1.1); lump(c, LUMP[kind], x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.7, 1.3), g, drag, sway, rest)
def lump(c, T, x, y, up, vx, vy, vu, g, drag, sway, rest):
    q = [x, y, up, vx, vy, vu]; t0, k0, lie = c.t, random.randrange(9), [None]
    def d(sc, t):
        if lie[0] is None:
            q[0] += q[3] + math.sin((t - t0) * .4 + k0) * sway; q[1] += q[4]; q[2] += q[5]; q[5] -= g; q[3] *= drag; q[4] *= drag; q[5] *= drag
            if q[2] <= 0: q[2] = 0; lie[0] = t if q[5] > -1.3 else None; q[5] *= -.35; q[3] *= .5; q[4] *= .5
        px = T[(k0 + ((lie[0] or t) - t0) // 4) % len(T)]; low = max(b for _, b in px); s = 0 if lie[0] is None else (t - lie[0]) * (low + 1) // rest
        if s <= low: sc.put(Cell({(a, b - low + s): v for (a, b), v in px.items() if b + s <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def bright(c, x, y, up, n, way, power=2.4, wide=70): c.burst('spark', x, y, up, n, power, way, wide, lift=1.0, life=13)
def thump(c, x, y, size):                            # weight on the ground: dust and a few clods to both sides, none over him
    n = round(2 * size) + 1; c.jolt = max(c.jolt, round(2 + 2 * size))
    for f in (-1, 1): c.dust(x + 5 * f, y, round(5 + 2 * size), f); lumps(c, 'clod', x + 7 * f, y - 1, 1, n, 1.1 * size + .3, 0 if f > 0 else 180, 70, 1.5 * size ** .5); lumps(c, 'turf', x + 6 * f, y, 1, n // 2, 1.2 * size, 0 if f > 0 else 180, 50, 1.2)
def shoulder(h): return h.x + {'down': -8, 'right': -2, 'up': 8, 'left': -6}[h.dir], h.y + (1 if h.dir != 'up' else -1), 9 + h.lift
def back(h): return 180 if h.f > 0 else 0
def fades(k, x, y): return noise2(x, y, 9) > k       # a mark goes grain by grain
def mark(c, px, x, y, n=26):                         # what he leaves in the turf: it stands, then the grass closes over it, 40 frames in all
    t0 = c.t; x, y = round(x), round(y)
    def d(sc, t):
        k = (t - t0 - n) / 14
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if fades(k, q[0] + x, q[1] + y)}), x, y)
    c.each.append(d)
PRINT = {(4, 0): '.ww..|wwwwg|..gg.', (5, 0): '..kkw.|wwwwww|.gwwwg|..g.g.', (4, 1): 'ww.|www|.wg|.g.', (5, 1): '.ww.|wwwg|.www|gww.|..g.'}
def print_(c, x, y, level, f=1, along=0, n=26): mark(c, {((a - 2) * f, b - 1): v for b, r in enumerate(PRINT[level, along].split('|')) for a, v in enumerate(r) if v != '.'}, x, y, n)
def furrow(c, now, x, y, w):                 # torn open as he slides: now() is where he is, None once he stops. thin and broken at first, deep and wide at its end, the sod pushed up there
    x, y = round(x), round(y); far, end = [0], [None]
    def d(sc, t):
        if end[0] is None:
            q = now()
            if q is None: end[0] = t; lumps(c, 'clod', x + far[0], y, 1, 2, .8, 0 if far[0] > 0 else 180, 80, 1.2)
            elif abs(q - x) > abs(far[0]): far[0] = round(q - x)
        k = 0 if end[0] is None else (t - end[0] - 24) / 14; f = 1 if far[0] >= 0 else -1; n = abs(far[0]); px = {}
        if k >= 1: return
        for i in range(n + 1):
            u = min(1, i / 26); X = x + i * f; m = round((soft(X * 1.2, 5, 3) - .5) * 3.4); r = w * (.3 + .7 * u) * (.5 + soft(X * 1.7, 9, 4))
            if u < .8 and soft(X * 1.4, 20, 6) < .36 - .2 * u: continue
            for j in range(-3, 4):
                if abs(j) <= r: px[i * f, m + j] = 'k' if j < 0 and j - 1 < -r and u > .55 and noise2(X, j, 5) > .45 else 'w'
                elif abs(j) <= r + 1 and noise2(X, j, 7) > .5: px[i * f, m + j] = 'g'
        if end[0] is not None:
            for a, b, v in ((1, -1, 'u'), (2, -1, 'u'), (1, 0, 'u'), (2, 0, 'w'), (3, 0, 'w'), (2, 1, 'k'), (1, 1, 'w')): px[(n + a) * f, b] = v
        sc.flat(Cell({q: v for q, v in px.items() if fades(k, q[0] + x, q[1] + y)}), x, y)
    c.each.append(d)
def live(c, h, level):
    x, y, up = shoulder(h); go = math.hypot(h.vx, h.vy); t = h.t + h.phase0
    if h.act == 'roll' and h.i in (0, 8): return
    if h.act == 'roll':
        if level >= 3 and h.t % 3 == 0: bright(c, h.x - 14 * h.f, h.y - 2, 1, level - 2, back(h), 1.6 + level * .3, 40)
        if level == 4 and h.i in (3, 6) and h.mem.get('bite') != h.i: h.mem['bite'] = h.i; divot(c, h.x - 4 * h.f, h.y, 2 + h.i // 3, h.f)      # 4 bites the turf twice, 5 ploughs it
        if level >= 4 and h.t % (5 if level == 4 else 3) == 0: lumps(c, 'clod' if h.t % 2 else 'turf', h.x - 9 * h.f, h.y - 1, 1, 1, 1.4, back(h), 50, 1.6)
        return
    if go < 1 and t % (150, 130, 110, 90)[level - 2] == 20: lumps(c, 'rust', x + (-3 if x < h.x else 3), y, up - 4, 1, .2, back(h), 40, .4)
    if level >= 4 and go > 2.4 and t % (26 if level == 4 else 15) == 0 and h.mem.get('tails') and h.mem['tails'][0].p:      # off the end of the cape, never over the plates
        p = h.mem['tails'][t // 3 % len(h.mem['tails'])].p[-1]; lumps(c, 'thread', p[0] - h.vx, h.y + (2 if h.dir == 'up' else -2), h.y - p[1], 1, .5, math.degrees(math.atan2(-h.vy, -h.vx)), 40, .3, .07, .94, .3, 5)
def step(c, h, level, run):
    n = 1 if h.i < 3 else -1; up = h.dir in ('up', 'down'); a, b = {'right': (-1, 0), 'left': (1, 0), 'up': (0, 1), 'down': (0, -1)}[h.dir]; x, y = h.x + (3 * n if up else 1), h.y + (0 if up else n)
    if level >= 4: print_(c, x, y, level, n if up else h.f, int(up), 6)
    if level < 3 or not run: return
    way = math.degrees(math.atan2(b, a)); lumps(c, 'turf' if level == 5 and n < 0 else 'clod', x + a * 6, y + b * 5, 1, 2 if level == 5 else 1, .5 + level * .15, way, 60, .8 + level * .1, rest=5)      # what flies up stays behind him
def rolled(c, h, level):
    if level == 2: bright(c, h.x - 6 * h.f, h.y - 1, 2, 3, back(h), 1.8)
    else: thump(c, h.x, h.y, (.4, .6, .9)[level - 3])
    if level == 5: furrow(c, lambda: h.x - 2 * h.f if h.act == 'roll' else None, h.x, h.y, 1.8)
def struck(c, h, level, move):
    x, y, up = shoulder(h); big = move in ('l3', 'heavy', 'heavy2')
    for q, a in zip(h.mem.get('w', ()), (.3, .2)): q.w += a * (1.5 if big else 1)      # the plates lean back with his arms
    if level >= 3: lumps(c, 'rust', x - 5 * h.f, y - 2, up, 1 + (level == 5), .8, back(h), 60, .9)
    if level >= 4 and big:                           # he digs his feet in
        for f in (-1, 1): print_(c, h.x + 4 * f, h.y, level, f); lumps(c, 'clod', h.x + 7 * f, h.y - 2, 1, 1, .7, 0 if f > 0 else 180, 40, 1.1)
def crack(c, x, y, f, l):                            # the turf gives under the weight: a torn dent, its far wall black, the sod pushed up round it
    px = {}; r = l / 2.4; n = lambda a, b: (soft(a + round(x) * 3, b * 2 + 40, 6) - .5) * .9
    for a in range(-round(r) - 5, round(r) + 6):
        for b in range(-6, 7):
            q = math.hypot(a / r, b / (r * .34)) + n(a, b);
            if q < 1: px[a * f, b] = 'g' if noise2(a // 2, b, 8) > .82 else 'w'
            elif q < 1.3: px[a * f, b] = 'g'
            if q < 1 and math.hypot(a / r, (b - 1) / (r * .34)) + n(a, b - 1) >= 1: px[a * f, b] = 'k'
    mark(c, px, x, y)
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); way = 0 if h.f > 0 else 180
    for q, a in zip(h.mem.get('w', ()), (.5, .3)): q.w -= a * (1.5 if big else 1); q.v += a * 2      # and tip over with the blow
    if level >= 3: lumps(c, 'iron', foe.x + 3 * h.f, foe.y + 1, foe.high, 1 + big + (level == 5), 1.5, way, 110, 1.8)
    if big and level >= 4: thump(c, foe.x - 4 * h.f, foe.y, .6 if level == 4 else 1.0)
    if big and level == 5: crack(c, foe.x - 6 * h.f, foe.y + 1, h.f, 21)
# the changes: he beats every plate out of the old bridge himself. nothing flies over his face: what comes, comes in from the sides at his shoulders, behind him
def fly(c, px, n, path, z=3, out=4, hold=0):         # a plate on its way: path(k 0..1) -> x, y, height, quarter turns; it breaks out of the turf in its first frames and may hang at its end
    t0 = c.t; x, y, _, _ = path(0); px = {p: 'n' if v == 'r' else v for p, v in px.items()}; lumps(c, 'clod', x, y, 1, 3, 1.1, None, 360, 1.7); lumps(c, 'turf', x, y, 1, 1, .8, None, 360, 1.4); crack(c, x, y, 1, 11)
    def d(sc, t):
        k = (t - t0) / n
        if not 0 <= k <= 1 + hold / n: return
        x, y, up, q = path(min(1, k)); q = ink(turned(px, q)); lo, hi = min(b for _, b in q), max(b for _, b in q); g = min(1, (t - t0 + 1) / out)
        sc.put(Cell({(a, b + round((hi - lo) * (1 - g))): v for (a, b), v in q.items() if b + (hi - lo) * (1 - g) <= hi}), x, y, lift=up, z=z)
    c.each.append(d)
def pose(h, n, act, i):
    h.act, h.i, h.dir, h.arc = act, i, 'down', None
    for _ in range(n): h.i = i; yield
    h.act = 'idle'
def ripped(c, X, Y, n):                              # threads off the hem, outward and low
    for f in (-1, 1): lumps(c, 'thread', X + 9 * f, Y - 1, 4, n, 1.5, 0 if f > 0 else 180, 70, .8, .1, .94, .2)
def rise(c, h, level):
    big = pick(SLAB['right'], level); X, Y = h.x, h.y
    if level == 2:                                   # a bent plate lies before him: he stamps on its end, it turns over, comes down on his shoulder and he goes down under it
        fly(c, big, 7, lambda k: (X - 14, Y + 5, 3, 1), out=6); yield from pose(h, 7, 'chop', 0)
        thump(c, X - 14, Y + 4, .6); fly(c, big, 10, lambda k: (X - 14 - 4 * math.sin(k * 3.1), Y + 3, 4 + 74 * k * (1 - k) + 6 * k, 1 + int(k * 3.9)), out=1); yield from pose(h, 10, 'chop', 2)
        h.set_level(2); c.jolt = 3; bright(c, X - 11, Y - 1, 10, 9, 190, 2.6, 100); c.dust(X - 5, Y, 6, -1); c.dust(X + 5, Y, 6, 1); yield from pose(h, 3, 'chop', 2)
    elif level == 3:                                 # three blows of his fist on his own iron: at each the grime jumps off, at the last the road shows
        for i in range(3):
            yield from pose(h, 3, 'chop', 0)
            if i == 1: h.set_level(3)
            c.jolt = 2 + i; bright(c, X - 11, Y - 1, 7, 5 + 2 * i, 180, 2.4, 90); lumps(c, 'rust', X - 12, Y - 1, 8, 1 + i, 1.2, 180, 80, 1.3)
            if i == 2: lumps(c, 'paint', X - 12, Y - 1, 8, 3, 1.5, 180, 100, 1.6)
            yield from pose(h, 4, 'chop', 2)
    elif level == 4:                                 # two halves torn out of the ground left and right close on him like a clamp; the cape rips
        for s, q in ((-1, NECK['down'][4]), (1, LOW['left'][4])): thump(c, X + 27 * s, Y + 1, .5); fly(c, q, 11, lambda k, s=s: (X + s * (29 - 17 * k ** 3), Y - 1, 5 + 20 * math.sin(k * math.pi) * (1 - k * .3), int((1 - k) * 3.9) * s))
        yield from pose(h, 7, 'chop', 0); yield from pose(h, 4, 'chop', 3); h.set_level(4); c.jolt = 4
        for s in (-1, 1): bright(c, X + 12 * s, Y - 1, 7, 7, 0 if s > 0 else 180, 2.8, 80)
        ripped(c, X, Y, 4); yield from pose(h, 5, 'chop', 2); yield from pose(h, 4, 'chop', 3)
    else:                                            # he goes on one knee, four plates close in on his shoulders one after the other, he stands up under all of it and the ground gives
        L = ((SCRAP[0], -30, -12, 2), (SCRAP[1], 30, 12, 2), (LOW['left'][4], 27, 13, 8), (big, -27, -14, 9)); N = [5 + 3 * i for i in range(4)]
        for i, (q, x0, x1, up) in enumerate(L): fly(c, q, N[i], lambda k, x0=x0, x1=x1, up=up, i=i: (X + lerp(x0, x1, k ** 2), Y - 2 - i * .2, 3 + (up - 3) * k + (50 + 10 * i) * k * (1 - k), int((1 - k) * 3.9)), z=0, out=2 + i, hold=16 - N[i])
        for i, (q, x0, x1, up) in enumerate(L): yield from pose(h, 5 if i == 0 else 3, 'sweep', 1); f = 1 if x1 > 0 else -1; c.jolt = 2 + i // 2; bright(c, X + x1 + 3 * f, Y - 2, up + 2, 4 + i, 180 if x1 < 0 else 0, 2.2, 90); c.dust(X + x1, Y, 4, f)
        yield from pose(h, 3, 'sweep', 1); h.set_level(5); yield from pose(h, 2, 'sweep', 1); thump(c, X, Y, 1.2); c.jolt = 5; crack(c, X, Y + 1, 1, 27); ripped(c, X, Y, 5); yield from pose(h, 3, 'idle', 0)
# the passives
def lunge(foe, x, n=9):                              # the crab draws back, slowly, then throws itself at him
    x0 = foe.x
    for k in range(10): foe.x = x0 + 5 * EASE['both']((k + 1) / 10); yield
    x1 = foe.x
    for k in range(n): foe.x = lerp(x1, x, EASE['into']((k + 1) / n)); yield
def divot(c, x, y, r, f):                             # one heel driven in while he staggers toward f: torn at its start, deep at its end, the sod heaped up behind the heel
    px = {}; x, y = round(x), round(y)
    for a in range(-r - 2, r + 3):
        for b in range(-2, 3):
            q = math.hypot(a / r, b / (.9 + r * .22)) + (soft((a + x) * 2, (b + y) * 3, 11) - .5) * (.5 if a > 0 else 1.1)
            if q < 1: px[a * f, b] = 'k' if a > r * .35 and b < 1 else 'w'
            elif q < 1.35: px[a * f, b] = 'g'
    if r > 2:
        for a, b, v in ((0, -1, 'u'), (1, -1, 'w'), (0, 0, 'u'), (1, 0, 'u'), (2, 0, 'w'), (0, 1, 'u'), (1, 1, 'k'), (0, 2, 'k')): px[(r + a) * f, b] = v
    mark(c, px, x, y)
def shove(c, h, l, n, act):                          # pushed back he staggers: one heel after the other bites, each deeper, the last one holds him
    x0 = h.x; B = [(k, (-1, 2)[i % 2], r) for i, (k, r) in enumerate(((.1, 1), (.38, 2), (.68, 3), (.98, 5)) if l > 16 else ((.3, 2), (.96, 4)))]
    for k in range(n):
        q = EASE['out']((k + 1) / n); h.x = x0 - l * q; h.act, h.i = act, 0
        while B and q >= B[0][0]:
            u, y, r = B.pop(0); divot(c, x0 - l * u + 2, h.y + y, r, -1)
            if r > 2: lumps(c, 'clod', x0 - l * u - r, h.y - 1, 1, r - 2, .9, 180, 60, 1.3)
        yield
def dark(): keys.press('', 0); keys.let('')            # the deed is over: the stage boxes go out
def knock(h, *v):
    for q, a in zip(h.mem['w'], v): q.v -= a; q.w += a * .3
def glance():
    c = Field(); h = Man(c, sys.modules[__name__], 2, 84, 48); f = Foe(c, 126, 48)
    def go():
        keys.say('level 2: a light blow shoves him'); yield from h.stand(14); yield from lunge(f, h.x + 14)
        c.stop = 2; h.flash = 2; h.act = 'hurt'; bright(c, h.x + 7, h.y, 9, 6, 0, 2, 160); f.vx = 1.8; yield from shove(c, h, 24, 12, 'hurt'); yield from h.stand(12)
        x0, y0 = f.x, f.y; keys.say(); keys.stick(1, 1)
        for k, _ in enumerate(h.go(84 - h.x, 28)): f.x, f.y = lerp(x0, 126, min(1, (k + 1) / 14)), lerp(y0, 76, min(1, (k + 1) / 14)); yield
        keys.stick(); h.dir = 'right'; h.set_level(3); bright(c, 74, 75, 9, 4, 180, 1.6)
        keys.say('level 3: he turns the slab into it'); yield from h.stand(12)
        for k, _ in enumerate(lunge(f, h.x + 18)):
            if k == 14: h.dir = 'up'
            yield
        c.stop = 3; knock(h, 1.8); f.vx, f.stunned = 1.2, 16; lumps(c, 'iron', h.x + 13, h.y - 2, 9, 2, 1.4, 0, 90, 2); x1 = h.x
        for k, _ in enumerate(shove(c, h, 12, 8, 'idle')):      # the sparks run up the slab's edge and off over his shoulder
            if k < 5: bright(c, h.x + 13 - 3 * k, h.y - 2, 5 + 2 * k, 5 - k, 200, 2.6, 30)
            yield
        h.dir = 'right'; keys.say('half the shove: he strikes at once'); keys.stick(1); h.act = 'run'
        while f.x - h.x > 20: h.x += 3; h.i = (h.i + 1) % 6; yield
        keys.stick(); keys.tap('light'); yield from h.strike('l1', [f], last=True, vx=2.4, up=1.6); yield from h.stand(9)
    return c.film(go(), n=168)
def unbroken():
    c = Field(); h = Man(c, sys.modules[__name__], 5, 80, 62); f = Foe(c, 122, 62)
    def wind(n):
        h.act, h.arc, h.i, h.ph = 'chop', 'chop', 0, 0
        for _ in range(n): yield
    def one(level, text):
        h.set_level(level); keys.say(text); yield from h.stand(10); keys.press('heavy', 1); yield from wind(4); yield from lunge(f, h.x + 15); c.stop = 3
        if level == 5:
            keys.say('hit in the wind up: it hurts, he goes on'); h.flash = 2; bright(c, h.x + 9, h.y + 1, 7, 9, 0, 2.6, 120); lumps(c, 'iron', h.x + 9, h.y, 8, 2, 1.2, 0, 90, 1.8); knock(h, 1.8, 1.4); f.vx, f.stunned = .5, 40; h.x -= 2; yield from wind(10); keys.stage(1); yield from wind(8); keys.let('heavy')
            for ph, n in ((1, 2), (2, 2), (3, 3), (4, 8)):
                h.ph, h.i = ph, min(3, ph)
                if ph == 1: h.x += 4
                if ph == 2: f.hit(3.2, 0, 3, 30, spin=12, cut=80, size=1.6); landed(c, h, 5, 'heavy', f); c.stop = 4
                for _ in range(n): yield
            h.act, h.arc = 'idle', None; dark(); keys.say('the blow lands all the same'); yield from h.stand(16)
        else:
            keys.let('heavy'); dark(); keys.say('the same hit breaks it'); h.arc = None; h.flash = 2; f.vx = 1.6; bright(c, h.x + 7, h.y, 9, 6, 0, 2, 160); yield from shove(c, h, 20, 12, 'hurt'); yield from h.stand(28)
    def go():
        yield from one(5, 'level 5: a heavy, slowly drawn'); f.x, f.y, f.vx, f.lift, f.vu, f.turn, f.spin, f.stunned, f.dir = 122, 62, 0, 0, 0, 0, 0, 0, 'left'; h.x = 80; yield from one(4, 'level 4: the same heavy')
    return c.film(go(), n=166)
PASSIVES = {3: glance, 5: unbroken}
