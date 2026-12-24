# weathers.py: The Long Wind: the wind has him and never leaves, a step a level. All his own red, torn longer each time.
# No sheet hangs here: every thread of the cape falls from the neck and bends off into the wind, what moves him moves that angle and the
# cloth further out gets it some frames later. The wind blows to the left of the world (angles: minus left, plus right), it never turns with him.
from him import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); WIND = -1
# fall: px a thread hangs before it bends, at the lee edge and at the far one; T: the tongues (from, to across the cloth, reach past the bend); cut: how far past the bend they part
# g: the cloth's weight against the wind; wave: how far it runs through; ends: the scarf's (length, higher or lower, phase)
CUT = {2: dict(fall=(4.4, 9.5), T=((0, .55, 6.6), (.55, 1, 2.6)), cut=9, g=1.12, wave=14, ends=((9, 6, 0),)),
       3: dict(fall=(1.6, 8.2), T=((0, .42, 9.8), (.58, 1, 8.4)), cut=1.6, g=.80, wave=16, ends=((8.5, 14, 0), (7, -6, 2.6))),
       4: dict(fall=(.4, 8.4), T=((0, .25, 9.6), (.36, .62, 9.8), (.74, 1, 7.6)), cut=1.2, g=.55, wave=18, ends=((8, 16, 0), (7.5, -6, 2.6))),
       5: dict(fall=(0, 8.8), T=((0, .2, 12.2), (.3, .42, 8.4), (.52, .74, 12.8), (.84, .92, 8), (.96, 1, 4)), cut=.6, g=.36, wave=20, ends=((9.8, 16, 0), (8, -4, 2.6)))}
def bend(level, wx, g=0): return math.degrees(math.atan2(wx, max(.12, CUT[level]['g'] + g)))
def gust(t): return 1 + .16 * math.sin(t * .085) + .10 * math.sin(t * .21 + 1)
def sail(h, fr):                                     # the angle the wind holds it at: a spring with a memory; yaw: how far a blow has thrown it round him, 0 the wind's side, 90 toward us, 180 against the wind
    M = h.mem; S = M.get('sail'); W = M.get('whip'); L = M.get('lv', max(2, h.level)); blow = M.get('wind', 1)
    if S is None: a = bend(L, WIND * blow); S = M['sail'] = dict(a=a, v=0, q=[a] * 40, y=0, u=0, qy=[0] * 40, l=1, d=.5, calm=0, w=0, ph=h.phase0 * .4)
    if 'fresh' in M: a = M.pop('fresh'); S.update(a=a, v=0, q=[a] * 40, l=1.1, y=0, u=0, qy=[0] * 40)      # out of the roll it still flies
    vx, vy = h.vx, h.vy; go = math.hypot(vx, vy); rest = bend(L, WIND * blow * gust(h.t)); to = bend(L, WIND * blow * gust(h.t) - max(-4, min(4, vx * abs(vx) * .17)), -vy * .10); k, l, d, calm, dm, w, round_ = .10, .86 + (0, 0, .045, .035, .035, .06)[L] * min(3.5, go), .5, 0, .78, 0, None
    if W:
        t0, n, big, f, way = W; i = h.t - t0; far = 14 if big == 2 else 9 if big else 6
        if i < n and big: to, k, calm, dm = 0, .42, 1, .5; round_ = (S['y'] + 180) // 360 * 360, .3      # before a heavy the wind holds its breath
        elif i < n: round_ = S['y'] - 14 * way, .4                                                        # a light: drawn back
        elif i < n + far:                                                                                 # it goes with the blade, all of it, flat round him
            if 'from' not in S: S['from'] = S['y']
            to, k, dm, l, d, w = -88, .3, .5, 1.3 if big else 1.2, .10, 1; S['a'] = lerp(S['a'], -88, .22 if big == 2 else .5); S['d'] = .10; S['l'] = lerp(S['l'], l, .5); e = 1 - (1 - (i - n + 1) / far) ** (1.7 if big == 2 else 3.4 if big else 1.9); round_ = S['from'] + way * (330 if big else 120) * e, 1
        else:                                                                                             # and the wind takes it back
            if 'from' in S: S.pop('from')
            w = max(0, 1 - (i - n - far) / 8); d = .4
            if i > n + far + 12: M.pop('whip')
    if round_ is None: home = round(S['y'] / 360) * 360; S['u'] = (S['u'] + (home - S['y']) * .10) * .66; S['y'] += S['u']
    else: S['u'] = (round_[0] - S['y']) * round_[1]; S['y'] += S['u']; S['u'] = max(-26, min(26, S['u']))
    if abs(S['y']) >= 360: n = int(S['y'] / 360) * 360; S['y'] -= n; S['qy'] = [q - n for q in S['qy']]; S.update({'from': S['from'] - n} if 'from' in S else {})
    S['v'] = (S['v'] + (to - S['a']) * k) * dm; S['a'] = max(-104, min(104, S['a'] + S['v'])); S['l'] = lerp(S['l'], l, .35); S['d'] = lerp(S['d'], d, .35); S['calm'] = lerp(S['calm'], calm, .5); S['w'] = lerp(S['w'], w, .5)
    S['ph'] += .27 + .05 * min(3.5, go); S['q'] = [S['a']] + S['q'][:39]; S['qy'] = [S['y']] + S['qy'][:39]; S['rest'] = rest; return S
def late(q, i): i = min(38.9, max(0, i)); j = int(i); return lerp(q[j], q[j + 1], i - j)
def flown(S, level, cx, y0, hw, long=1):             # the cape, thread by thread; each px takes the letter most threads give it. Two sheets: what hangs or flies before him, what is behind him
    C = CUT[level]; votes = {}; a0 = S['a']; cy = math.cos(math.radians(S['y'])); N = 72; side = max(-1, min(1, -a0 / 25 * cy)); more = max(0, min(1, (abs(a0) - abs(S['rest'])) / 45)); amp = C['wave'] * (1 - .9 * S['calm']); w0 = S['w']
    for i in range(N + 1):
        c = i / N * 2 - 1; m = max(0, min(1, .5 + .5 * c * side)); fall = lerp(*C['fall'], m) * (1 - .55 * more); x, H, G, r = cx + c * hw, abs(c) * .5, 0, 0; T = C['T']; j = min(range(len(T)), key=lambda j: abs(m - (T[j][0] + T[j][1]) / 2)); a, b, reach = T[j]; u = (m - a) / (b - a); gap = not 0 <= u <= 1
        end = fall + (C['cut'] if gap else reach * S['l'] * long - (2.6 if level < 4 else 4) * abs(u * 2 - 1) ** 2) - (level > 3) * 2.4 * noise2(i // 3, level); p = 0; low = -y0 - (1, 1, 2, 1, 1)[j]; fan = w0 * (m - .5) * 34
        while p < end:
            w = max(0, min(1, (p - fall + 2) / 5)); w = w * w * (3 - 2 * w); ph = .42 * p - S['ph'] + j * .9; Y = math.radians(late(S['qy'], p * S['d']) + fan)
            A = math.radians(late(S['q'], p * S['d']) * (.10 + .90 * w) + amp * w * math.sin(ph)); s = math.sin(A) * .25; x += s * math.cos(Y); G += abs(s) * math.sin(Y) * .5; H = max(-.5, H + math.cos(A) * .25); p += .25
            if H > low + .49:
                if abs(s) < .13: break
                H = low + .49                         # what reaches the ground slides along it
            lit = math.sin(ph - .9); left = end - p; q = 'w' if lit < -.9 and p > fall or u > .62 and p > fall - 2 + 2 * m or abs(m - .97) < .07 and p > 2 or level < 4 and abs(m - .55) < .05 and p > 4 else 'r'
            if gap: q = 'k' if p > fall - 1 else 'w' if p > 2.5 else 'r'
            elif level > 3 and reach > 9.7 and (left < 1.4 or left < 4 and u < .28): q = 'e' if level > 4 and left < 1.1 and u < .6 else 'u'
            k = (round(x), round(y0 + H + G)); lay = 1 if G > .6 else -1 if G < -.6 else 0; v = votes.setdefault(lay, {}).setdefault(k, {}); v[q] = v.get(q, 0) + 1
    return {lay: whole(v) for lay, v in votes.items()}
def whole(votes):                                    # the told px, holes shut, crumbs gone
    out = {k: max(v, key=lambda c: (v[c], c)) for k, v in votes.items() if sum(v.values()) > 2}
    for x, y in {(x + a, y + b) for x, y in out for a, b in N4} - set(out):
        n = [out[q] for q in ((x + a, y + b) for a, b in N4) if q in out]
        if len(n) > 2: out[x, y] = n[0]
    return {q: c for q, c in out.items() if sum((q[0] + a, q[1] + b) in out for a in (-1, 0, 1) for b in (-1, 0, 1)) > 2}
def ribbon(S, x, y, n, up, ph, top):                 # an end of his scarf, light, it runs ahead of the cloth
    out = {}; w = min(1, abs(S['a']) / 50); f = 1 if S['a'] > 0 else -1; G = 0
    for i in range(int(n * S['l'] * 4)):
        s = i / 4 / n; z = .68 * i / 4 - S['ph'] * 1.25 + ph; A = late(S['q'], i / 4 * S['d'] * .7) + f * up * w + (14 + 32 * s) * math.sin(z) * (1 - .9 * S['calm']); A = math.radians(max(-128, min(128, A))); Y = math.radians(late(S['qy'], i / 4 * S['d'] * .7)); v = math.sin(A) * .25
        x += v * math.cos(Y); G += abs(v) * math.sin(Y) * .5; y = max(top, y + math.cos(A) * .25)
        if y > -1: break
        out[round(x), round(y + G)] = 'r'
        if s < .62: v = math.sin(A) ** 2 > .5; out.setdefault((round(x) + (0 if v else 1), round(y + G) + (1 if v else 0)), 'w')
    return out, G
def inked(px): return {**ink(px), **px}
# what lies on his chest from the front: the cloth blown over his shoulders and off to the lee side. x from -10 on, drawn for the wind from the right
FRONT = {}
def front(level, top, rows): FRONT[level] = {(x - 10, top + y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
front(2, -9, '''
....krrrrrwk........
....krrrrrwk........
...krrrrwk..........
...krrrrwk..........
..krrrwk............
..krrwwk............
..krwwk.............
...kkk..............
''')
front(3, -9, '''
....krrrrrwkrrwk....
....krrrrwk.krwk....
...krrrrrwk.krwk....
...krrrrwk..krwk....
..krrrrwk...kwwk....
..krrrwk....kkk.....
...kkkk.............
''')
front(4, -9, '''
....krrrrrrrrrwk....
....krrrrrrrrrwk....
...krrrrrrrrwwk.....
...krrrrrrwwkk......
..krrrrrwwkk........
..krrrrwkk..........
...kkkkk............
''')
front(5, -9, '''
....krrrrrrrrrrk....
...krrrrrrrwwrrk....
...krrrrwwwrrrwk....
..krrrwwrrrrrwwk....
..krwwrrrrrwwkk.....
..kwrrrrrwwkk.......
..krrrwwwkk.........
''')
def comb(px, fr, lee, t, calm):                      # his hair laid to the lee side by the wind
    x0, x1, top, chin = fr.head; out = dict(px); L = x0 if lee < 0 else x1; R = x1 if lee < 0 else x0; hair = lambda q: fr.part.get(q) in ('hair', 'ink') and q[1] < chin - 1
    for (x, y) in list(px):                          # the windward tufts lie down
        if hair((x, y)) and y < chin - 2 and (x == R - lee * 1 or x == R) and sum((x + a, y + b) in px for a, b in N4) < 3: out.pop((x, y), None)
    for (x, y), c in px.items():
        if hair((x, y)) and c in 'wu' and top + 1 <= y < chin - 3: out[x, y] = 'u' if (x * lee * -1 + 2 * y) % 5 < 2 else 'w'
    far = max(x for x, y in out if y < chin - 1) if lee < 0 else min(x for x, y in out if y < chin - 1)
    for i, y in enumerate((top + 3, top + 5, top + 8)):
        e = [x for x in range(x0 - 2, x1 + 3) if (x, y) in out]
        if not e: continue
        x = min(e) if lee < 0 else max(e); n = 2 if (t // 5 + i) % 3 and not calm else 1
        for j in range(n):
            if (x + lee * j - far) * lee <= 12: out[x + lee * j, y] = 'uw'[j % 2] if fr.part.get((x + lee * j, y)) != 'face' else out[x, y]
    top_ = min(y for _, y in out)
    return out
def off(fr, level):                                  # him without the hanging cape: what is left of the red under it is his tunic
    nx, ny = fr.neck; body = {}; gone = lambda x: (x - nx) * fr.back >= 3 if fr.back else fr.dir == 'up' and not -5 < x - nx < 4
    for (x, y), c in fr.px.items():
        a = fr.part[x, y]; cloth = a == 'cloth' and y > ny + 1
        if (cloth or a == 'leg' and fr.dir == 'up') and gone(x): continue
        body[x, y] = ('w' if c == 'r' else 'k') if cloth and fr.dir != 'down' else c
    for (x, y), c in list(body.items()):
        if c == 'k' and y > ny + 1 and gone(x) and not any(body.get((x + i, y + j), 'k') != 'k' for i in (-1, 0, 1) for j in (-1, 0, 1)): del body[x, y]
    return body
def kept_(fr):
    ny = fr.neck[1]; keep = {p for p, a in fr.part.items() if a in ('face', 'hair', 'hand') or (a == 'ink' and p[1] < ny - 1)}
    return keep | {(x + i, y + j) for (x, y), a in fr.part.items() if a == 'hand' for i, j in N4 if fr.part.get((x + i, y + j)) == 'ink'}
def worn(h, fr, level):
    fr = seen(fr.act, fr.dir, fr.i); h.mem['lv'] = level
    if fr.roll: return tumbled(h, fr, level)
    S = sail(h, fr); d = fr.dir; nx, ny = fr.neck; body = off(fr, level); cy = math.cos(math.radians(S['y'])); aim = S['a'] * cy; lee = -1 if aim < 0 else 1; lean = max(-1, min(1, aim / 30)); keep = kept_(fr); free = lambda P: {p: c for p, c in P.items() if p not in keep}
    if level > 3: body = comb(body, fr, WIND if abs(aim) < 30 else lee, h.t, S['calm'] > .5)
    cx, hw = {'down': (nx + .5, 4.6), 'up': (nx - .5, 4.6)}.get(d, (nx + fr.back * 1.5, 2.6)); sheets = flown(S, level, cx, ny + 1, hw, h.mem.get('long', 1) * (.92 if fr.back else 1)); ahead_ = fr.back * lee < 0; over, under = {}, {}
    for n, up, ph in CUT[level]['ends']:
        E, G = ribbon(S, (cx + lean * (hw + .5)) if not fr.back else nx + lean * 3, ny + (up < 0) - .6, n * (.8 if ahead_ and not S['w'] > .2 else .92 if fr.back else 1), up - 26 * ahead_ * (1 - min(1, S['w'])), ph, ny - 1 - 2 * S['w']); X = over if G > .6 or G > -.6 and (d == 'up' or ahead_) else under
        for q, c in inked(E).items(): X.setdefault(q, c)
    mid = inked(sheets.get(0, {})); fore = inked(sheets.get(1, {})); aft = inked(sheets.get(-1, {})); thin = lambda P, s: {q: c for q, c in P.items() if c != 'k' or q in s or not (fr.part.get(q) == 'cloth' and q[1] <= ny + 1)}
    if d == 'down':
        F = {(x + nx + 1, y + ny + 10): c for (x, y), c in FRONT[level].items()}
        if aim > 25: F = {(2 * nx - x + 1, y): c for (x, y), c in F.items()}
        return finish(Look(body, {**under, **aft, **mid}, free({**F, **fore, **over})))
    return finish(Look(body, {**under, **aft}, free({**thin(mid, sheets.get(0, {})), **fore, **over})))
def tumbled(h, fr, level):                           # in a roll the cape goes round with him, its torn end streams off behind the ball
    n = h.t; f = h.f; d = fr.dir; h.mem['fresh'] = -80 * f if d in ('left', 'right') else -70; C = CUT[level]; xs = [x for x, _ in fr.px]; ys = [y for _, y in fr.px]; bx, by = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; rx, ry = (max(xs) - min(xs)) / 2 - 1, (max(ys) - min(ys)) / 2 - 1
    base = {'right': 180, 'left': 0, 'down': 230, 'up': 125}[d]; spin = 24 * math.sin(fr.i * 1.55); k = len(C['T']); votes = {}; turn = -f if d in ('left', 'right') else -1; side = d in ('left', 'right'); long = .72 if side else .62
    for j, (_, _, reach) in enumerate(C['T']):
        o = (j - (k - 1) / 2) * {2: 58, 3: 46, 5: 29}[k] * (1 if side else .7); wide = {2: 2.2, 3: 2.0, 5: 1.6}[k]; L = max(5, reach * long)
        for e in range(-6, 7):
            c = e / 6; A = math.radians(base + spin + o + c * 9); x, y = bx + math.cos(A) * rx * .8, by + math.sin(A) * ry * .8; H = math.radians(base + (0 if side else -22 if d == 'down' else 22) + o * .1 + spin * .35); p = 0
            while p < L + 2 - 1.5 * abs(c):
                z = .55 * p - n * .75 + j; B = H + math.radians(34) * math.sin(z) * min(1, p / 4); x += math.cos(B) * .25; y += math.sin(B) * .25; p += .25; w = wide * (1 - .8 * p / (L + 2)); q = 'w' if c * turn > .35 else 'u' if level > 3 and p > L + .3 and reach > 9.7 else 'r'
                X, Y = x - math.sin(B) * c * w, y + math.cos(B) * c * w
                if Y < 0: v = votes.setdefault((round(X), round(Y)), {}); v[q] = v.get(q, 0) + 1
    T = whole(votes); body = dict(fr.px)
    if d == 'up': return finish(Look(body, {}, {q: c for q, c in inked(T).items() if fr.part.get(q) not in ('hair', 'hand')}))
    return finish(Look(body, inked(T)))
def finish(L):                                       # ink wherever something of him ends without it; nothing lies under the ground
    A = {**L.behind, **L.body, **L.front}
    for (x, y), c in A.items():
        if c == 'k': continue
        for a, b in N4:
            if (x + a, y + b) not in A: L.behind[x + a, y + b] = 'k'
    return L
@functools.lru_cache(maxsize=None)
def seen(act, dir, i):                               # in a whirl he shows his back for a frame, or his face: the cape hangs by what is seen
    fr = frame(act, dir, i); eyes = 'W' in {fr.px[q] for q, a in fr.part.items() if a == 'face'}; skin = sum(a == 'face' for a in fr.part.values())
    if fr.roll or fr.back or act == 'roll' or (dir == 'down' and skin > 3) or (dir == 'up' and not eyes): return fr
    fr = copy.copy(fr); fr.dir = 'up' if dir == 'down' else 'down'; return fr
def dress(h, fr, level): return worn(h, fr, level)
# what the wind carries: blades of grass and one leaf, drawn, a dark side each; what it does to the grass
def drawn(*rows): return [{(x - 2, y - 1): c for y, r in enumerate(R.split('/')) for x, c in enumerate(r) if c != '.'} for R in rows]
BLADES = drawn('....g/..ggn/ggn../n....', '..g./..gn/.gg./.gn./gn..', 'gg.../.nggg/...ng', 'g.../gg../.ng./..gg/...n')
LEAF = [inked(p) for p in ({(0, 0): 'w', (1, 0): 'u', (1, -1): 'o', (2, -1): 'o', (3, -1): 'u'}, {(0, 0): 'u', (1, 0): 'u', (2, 0): 'o', (3, 0): 'w'}, {(0, -1): 'w', (1, -1): 'o', (1, 0): 'u', (2, 0): 'u'}, {(0, 0): 'w', (0, -1): 'u', (1, -1): 'o', (1, -2): 'o'})]
RAG = [inked(p) for p in ({(0, 0): 'w', (1, 0): 'r', (2, 0): 'r', (2, -1): 'r', (3, -1): 'u'}, {(0, -1): 'u', (1, -1): 'r', (1, 0): 'r', (2, 0): 'w', (3, 0): 'w'}, {(0, 0): 'w', (1, 0): 'r', (2, 0): 'r', (3, 0): 'u'})]
def carried(c, x, y, up, vx, vu, kind=BLADES, life=14, a0=0, z=-6):       # flies off, and the wind takes it to its side
    Q = dict(x=x, up=up, vx=vx, vu=vu, t=0)
    def d(sc, t):
        Q['t'] += 1
        if Q['t'] > life or Q['up'] < 0: return
        Q['vx'] += (WIND * 3.4 - Q['vx']) * .16; Q['vu'] -= .13; Q['x'] += Q['vx']; Q['up'] += Q['vu']; sc.put(Cell(kind[(a0 + Q['t'] // 3) % len(kind)]), Q['x'], y, lift=max(0, Q['up']), shadow=False, z=z)
    c.each.append(d)
def laid(c, x, y, r, a0, a1, life=36, run=6):        # grass laid down in a bow round him, the way the cloth went; it stands up again in patches
    t0 = c.t; seed = random.randrange(99); px = {}
    for ring in range(3):
        R = r - ring * 2.6
        for n in range(int(abs(a1 - a0) / 360 * 2 * math.pi * R / 5)):
            k = (n + noise2(n, ring, seed) * .7) * 5 / (abs(a1 - a0) / 360 * 2 * math.pi * R); q = noise2(n + 31, ring, seed) + ring * .16
            if k > 1 or q > .74: continue
            for j in range(4 if ring < 2 else 2):
                a = math.radians(lerp(a0, a1, k)) + math.copysign(j / R, a1 - a0); g = R * (.72 + .5 * k) + j * .5 + noise2(n, ring + 9, seed) * 2; px[round(math.cos(a) * g), round(math.sin(a) * g * .46)] = ('w' if j == 0 and ring == 0 and n % 3 == 0 else 'g', k, q)
    def d(sc, t):
        n = t - t0
        if n < life: sc.flat(Cell({p: v for p, (v, k, q) in px.items() if k * run <= n and q < 1.1 - max(0, n - life * .45) / (life * .55) * 1.1}), x, y)
    c.each.append(d)
def sweep(c, y, n=12, deep=16):                      # a gust runs through the grass from the wind's side, the whole field bows to it
    t0 = c.t; seed = random.randrange(99); w = c.sc.w
    def d(sc, t):
        k = (t - t0) / n
        if k > 1.2: return
        px = {}; x0 = w * (1.08 - 1.16 * k)
        for i in range(34):
            a, b = noise2(i, 1, seed) * 34, round((noise2(i, 2, seed) - .5) * 2 * deep); X = round(x0 + a + abs(b) * .5)
            for j in range(3 + i % 3): px[X + j, b - (j < 2)] = 'g'
        sc.flat(Cell({(a, b): v for (a, b), v in px.items() if 0 <= a < w}), 0, y)
    c.each.append(d)
def circling(c, h):                                  # at 5 what lies about goes with him: four blades and a leaf round his feet, never lying still but in the silence before a heavy
    O = h.mem['round'] = dict(a=h.phase0 * .5, r=1.7, up=1, x=h.x, y=h.y); P = ((0, 1, 1), (1.5, .86, 5), (2.6, 1.08, 2), (3.9, .92, 7), (5.0, 1, 4))
    def d(sc, t):
        if h.mem.get('round') is not O or h.hidden: return
        S = h.mem.get('sail') or dict(calm=0, w=0); go = math.hypot(h.vx, h.vy); still = S['calm'] > .5; O['a'] += (.02 if still else .13 + .20 * S['w'] + .03 * go) * -1; O['r'] = lerp(O['r'], 1 + .45 * S['w'], .16); O['up'] = lerp(O['up'], 0 if still else 1, .4 if still else .12); O['x'] = lerp(O['x'], h.x - 3.2 * h.vx, .30); O['y'] = lerp(O['y'], h.y - 2.2 * h.vy, .30)
        for i, (b, r, u) in enumerate(P):
            a = O['a'] * (1 + .06 * (i % 2)) + b; x, y = O['x'] - 1 + math.cos(a) * 13 * r * O['r'], O['y'] + math.sin(a) * 5 * r * O['r']; V = LEAF if i == 4 else BLADES
            sc.put(Cell(V[int(a * -1.6 + i) % 4]), x, y, lift=max(0, (u + 2 * math.sin(a * 2 + i)) * O['up']) * (.3 if math.sin(a) > 0 else 1), shadow=False, z=.6 if math.sin(a) > 0 and go < 1.5 else -.5)
    d.stays = True; c.each.append(d)
def wake(c, x, y, f, vy):                            # a run at 5: the grass behind him lies down along his way, two torn lines
    t0 = c.t; seed = random.randrange(99); px = {}
    for side in (-1, 1):
        for n in range(3):
            if noise2(n, side, seed) < .2: continue
            for j in range(4):
                a, b = n * 6 + j + noise2(n, side + 5, seed) * 3, side * (3.4 + n * .7) - (j > 1) * .6 * side
                px[(round(-f * a), round(b)) if not vy else (round(b * 1.6), round(-vy * a))] = ('w' if j == 0 and n == 1 else 'g', n)
    def d(sc, t):
        k = t - t0
        if k < 24: sc.flat(Cell({p: v for p, (v, n) in px.items() if n * 2 <= k and k < 24 - 4 * n}), x, y)
    c.each.append(d)
def live(c, h, level):
    if level == 5 and 'round' not in h.mem: circling(c, h)
    if level in (3, 4) and (h.t + h.phase0 * 9) % (120 - 15 * level) == 30: carried(c, h.x + 11, h.y - 2, 3, -1, .9, a0=h.t)
def step(c, h, level, run):                          # a run throws up a blade now and then, a walk nothing
    n = h.mem['n'] = h.mem.get('n', 0) + 1
    if run and level == 5: wake(c, h.x - 4 * h.f * (h.dir in ('left', 'right')), h.y, h.f, {'down': 1, 'up': -1}.get(h.dir, 0))
    if run and level > 2 and n % (7 - level) == 0: carried(c, h.x - 3 * h.f, h.y + 1, 1, -.8 * h.f, 1.2, a0=n)
def rolled(c, h, level):
    for i in range(min(2, level - 2)): carried(c, h.x - 2 + 5 * i, h.y + i, 2, -h.f * (1.2 + i), 1.3, a0=i)
def struck(c, h, level, move):                       # way: which side round him the cloth goes, before him or behind
    big = move in ('l3', 'heavy', 'heavy2'); a = LIGHT[move][1]; h.mem['whip'] = (h.t, a // 2, big, h.f, 1 if move == 'l1' else -1)
def landed(c, h, level, move, foe):                  # the wind goes where he strikes: the grass lies down in its way
    big = move in ('l3', 'heavy', 'heavy2'); f = h.f
    if big and level > 2: laid(c, h.x, h.y, (0, 0, 0, 15, 17, 20)[level], (-50, -60, 10)[level - 3], (50, 90, -230)[level - 3])
    for i in range(min(3, level - 1) if big else level > 3): carried(c, foe.x - 4 * f + 3 * i, foe.y + i - 1, 3 + 2 * i, f * (2.4 - .5 * i), 1.5 - .2 * i, RAG if i == 2 and move != 'heavy' else BLADES, a0=i)
def rise(c, h, level):                               # the wind finds him once more, and stays a little stronger each time
    def grown():
        M = {k: v for k, v in h.mem.items() if k in ('sail', 'whip', 'wind')}; M.update(long={2: .5, 3: .7, 4: .75, 5: .7}[level]); h.set_level(level); h.mem.update(M)
    if level == 2:                                   # a breeze, the first: the hem lifts, the scarf's end finds it
        sweep(c, h.y, 14, 10); carried(c, h.x + 34, h.y + 2, 7, -3, .7, life=22)
        for k in range(18):
            if k == 6: grown(); h.mem['sail'] = None; h.mem.pop('sail'); h.mem['wind'] = 0; h.look()
            if k >= 6: h.mem['wind'] = lerp(0, 1.9, min(1, (k - 6) / 4)) if k < 11 else lerp(1.9, 1, (k - 10) / 8); h.mem['long'] = min(1, .5 + (k - 6) * .08)
            yield
    if level == 3:                                   # it holds its breath, then a push from the side: the cloth tears in two, a strip goes with it
        for k in range(20):
            h.mem['wind'] = max(0, 1 - k * .3) if k < 6 else 3.2 if k < 13 else lerp(3.2, 1, (k - 12) / 7); h.act = 'hurt' if 7 <= k < 12 else 'idle'; h.i = 0
            if k == 4: sweep(c, h.y, 9, 14)
            if k == 9: grown(); carried(c, h.x - 10, h.y, 7, -2.6, 1.2, RAG, 18); carried(c, h.x + 6, h.y + 1, 2, -1, 1.4)
            if k > 9: h.mem['long'] = min(1, .7 + (k - 9) * .05)
            yield
    if level == 4:                                   # two gusts, he sets himself against them, side on
        for k in range(22):
            h.mem['wind'] = (2.6 if k < 6 else .8 if k < 9 else 4 if k < 16 else lerp(4, 1, (k - 15) / 6)); h.dir = 'right' if 2 <= k < 18 else 'down'; h.act = 'walk' if 9 <= k < 16 else 'idle'; h.i = 1
            if k in (0, 7): sweep(c, h.y, 10, 18)
            if k == 10: grown(); carried(c, h.x - 11, h.y, 8, -2.8, 1.0, RAG, 18); carried(c, h.x - 9, h.y, 4, -2.4, 1.3, RAG, 18, 1)
            if k > 10: h.mem['long'] = min(1, .75 + (k - 10) * .04)
            yield
    if level == 5:                                   # all of it falls still. Then it comes round him and does not leave
        h.mem['whip'] = (h.t, 6, 2, 1, -1)
        for k in range(22):
            h.act = 'hurt' if 7 <= k < 13 else 'idle'; h.i = 0
            if k == 7: grown(); circling(c, h); h.mem['round']['r'] = 2.2; laid(c, h.x, h.y, 22, 190, -45, 40, 13)
            if k > 7: h.mem['long'] = min(1.15, .7 + (k - 7) * .09) if k < 16 else lerp(1.15, 1, (k - 15) / 6)
            yield
    h.act, h.dir = 'idle', 'down'; h.mem['long'] = h.mem['wind'] = 1
