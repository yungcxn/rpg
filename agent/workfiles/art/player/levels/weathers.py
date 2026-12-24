# weathers.py: The Long Wind: the wind has him and never leaves, a step a level. All his own red, torn longer each time.
# No sheet hangs here: every thread of the cape falls from the neck and bends off into the wind, what moves him moves that angle and the
# cloth further out gets it some frames later. The wind blows to the left of the world (angles: minus left, plus right), it never turns with him.
from him import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); WIND = -1
# fall: px a thread hangs before it bends, at the lee edge and at the far one; T: the tongues (from, to across the cloth, reach past the bend); cut: how far past the bend they part
# g: the cloth's weight against the wind; wave: how far it runs through; ends: the scarf's (length, higher or lower, phase)
CUT = {2: dict(fall=(5.0, 9.5), T=((0, .55, 5.4), (.55, 1, 2.4)), cut=9, g=1.25, wave=13, ends=((7, 6, 0),)),
       3: dict(fall=(1.6, 8.2), T=((0, .42, 9.0), (.55, 1, 7.0)), cut=1.6, g=.80, wave=16, ends=((8, 14, 0), (6.5, -6, 2.6))),
       4: dict(fall=(.4, 8.4), T=((0, .25, 9.6), (.36, .62, 11.4), (.74, 1, 7.6)), cut=1.2, g=.55, wave=18, ends=((9.5, 14, 0), (7.5, -6, 2.6))),
       5: dict(fall=(0, 8.4), T=((0, .12, 9.6), (.2, .36, 14.0), (.45, .56, 9.6), (.65, .82, 13.6), (.9, 1, 6.0)), cut=.8, g=.42, wave=20, ends=((11, 14, 0), (8.5, -4, 2.6)))}
def bend(level, wx, g=0): return math.degrees(math.atan2(wx, max(.12, CUT[level]['g'] + g)))
def gust(t): return 1 + .16 * math.sin(t * .085) + .10 * math.sin(t * .21 + 1)
def sail(h, fr):                                     # the angle the wind holds it at: a spring with a memory
    M = h.mem; S = M.get('sail'); W = M.get('whip'); L = h.level if h.level > 1 else 2; L = M.get('lv', L); blow = M.get('wind', 1)
    if S is None: a = bend(L, WIND * blow); S = M['sail'] = dict(a=a, v=0, q=[a] * 40, l=1, d=.5, calm=0, ph=h.phase0 * .4, t=h.t)
    if 'fresh' in M: a = M.pop('fresh'); S.update(a=a, v=0, q=[a] * 40, l=1.1)      # out of the roll it still flies
    vx, vy = h.vx, h.vy; rest = bend(L, WIND * blow * gust(h.t)); to = bend(L, WIND * blow * gust(h.t) - max(-4, min(4, vx * abs(vx) * .17)), -vy * .10); k, l, d, calm, dm = .10, 1 + .05 * min(3.5, math.hypot(vx, vy)), .5, 0, .78
    if W:
        i = h.t - W[0]; n, big, f = W[1:]; far = 7 if big else 4
        if i < n and big: to, k, calm, dm = 0, .42, 1, .5                                                 # before a heavy the wind holds its breath
        elif i < n: to, k = -30 * f, .25                                                                  # a light: drawn in
        elif i < n + far: to, k, l, d = (112 if big else 92) * f, .42, 1.34 if big else 1.12, .32        # it goes with the blade
        elif i < n + far + 10: d = .4                                                                     # and the wind takes it back
        else: M.pop('whip')
    S['v'] = (S['v'] + (to - S['a']) * k) * dm; S['a'] = max(-104, min(104, S['a'] + S['v'])); S['l'] = lerp(S['l'], l, .35); S['d'] = lerp(S['d'], d, .35); S['calm'] = lerp(S['calm'], calm, .5)
    S['ph'] += .27 + .05 * min(3.5, math.hypot(vx, vy)); S['q'] = [S['a']] + S['q'][:39]; S['rest'] = rest; return S
def late(q, i): i = min(38.9, max(0, i)); j = int(i); return lerp(q[j], q[j + 1], i - j)
def flown(S, level, cx, y0, hw, hung=0, long=1, ground=0):      # the cape, thread by thread; each px takes the letter most threads give it
    C = CUT[level]; a0 = S['a']; votes = {}; N = 72; side = max(-1, min(1, -a0 / 25)); more = max(0, min(1, (abs(a0) - abs(S['rest'])) / 45)); amp = C['wave'] * (1 - .9 * S['calm'])
    for i in range(N + 1):
        c = i / N * 2 - 1; m = .5 + .5 * c * side; m = max(0, min(1, m)); fall = lerp(*C['fall'], m) * (1 - .55 * more); x, y = cx + c * hw, y0 + abs(c) * .5; T = C['T']; j = min(range(len(T)), key=lambda j: abs(m - (T[j][0] + T[j][1]) / 2)); a, b, reach = T[j]; u = (m - a) / (b - a); gap = not 0 <= u <= 1
        end = fall + (C['cut'] if gap else reach * S['l'] * long - 2.6 * abs(u * 2 - 1) ** 2); p = 0; low = ground - (1, 1, 2, 1, 1)[j]
        while p < end:
            w = max(0, min(1, (p - fall + 2) / 5)); w = w * w * (3 - 2 * w); ph = .42 * p - S['ph'] + j * .9
            A = math.radians(late(S['q'], p * S['d']) * (.10 + .90 * w) + amp * w * math.sin(ph)); x += math.sin(A) * .25; y = max(y0 - .5, y + math.cos(A) * .25); p += .25
            if y > low + .49: break
            lit = math.sin(ph - .9); left = end - p; q = 'w' if lit < -.9 and p > fall or u > .62 and p > fall - 2 + 2 * m or abs(m - .97) < .07 and p > 2 or level < 4 and abs(m - .55) < .05 and p > 4 else 'r'
            if gap: q = 'k' if p > fall - 1 else 'w' if p > 2.5 else 'r'
            elif level > 3 and left < 2.6 and reach > 10: q = 'e' if u < .5 and left < 1.8 else 'u'
            k = (round(x), round(y)); v = votes.setdefault(k, {}); v[q] = v.get(q, 0) + 1
    out = {k: max(v, key=lambda c: (v[c], c)) for k, v in votes.items() if sum(v.values()) > 2}
    for x, y in {(x + a, y + b) for x, y in out for a, b in N4} - set(out):
        n = [out[q] for q in ((x + a, y + b) for a, b in N4) if q in out]
        if len(n) > 2: out[x, y] = n[0]
    return {q: c for q, c in out.items() if sum((q[0] + a, q[1] + b) in out for a in (-1, 0, 1) for b in (-1, 0, 1)) > 2}
def ribbon(S, x, y, n, up, ph, top):                 # an end of his scarf, light, it runs ahead of the cloth
    out = {}; w = min(1, abs(S['a']) / 50); f = 1 if S['a'] > 0 else -1; y0 = y
    for i in range(int(n * S['l'] * 4)):
        s = i / 4 / n; z = .68 * i / 4 - S['ph'] * 1.25 + ph; A = late(S['q'], i / 4 * S['d'] * .7) + f * up * w + (14 + 32 * s) * math.sin(z) * (1 - .9 * S['calm']); A = math.radians(max(-128, min(128, A))); x += math.sin(A) * .25; y = max(top, y + math.cos(A) * .25)
        if y > -1: break
        t = math.sin(z - .8) < -.75; out[round(x), round(y)] = 'r'
        if s < .45: v = math.sin(A) ** 2 > .5; out.setdefault((round(x) + (0 if v else 1), round(y) + (1 if v else 0)), 'w')
    return out
def inked(px): return {**ink(px), **px}
# what lies on his chest from the front: the cloth blown over his shoulders and off to the lee side. x from -10 on, drawn for the wind from the right
FRONT = {}
def front(level, top, rows): FRONT[level] = {(x - 10, top + y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
front(2, -9, '''
....krrrrw..........
....krrrwk..........
...krrrwk...........
...krrwk............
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
    for i, y in enumerate((top + 1, top + 4, top + 7)):
        e = [x for x in range(x0 - 2, x1 + 3) if (x, y) in out]
        if not e: continue
        x = min(e) if lee < 0 else max(e); n = 2 if (t // 5 + i) % 3 and not calm else 1
        for j in range(n): out[x + lee * j, y] = 'uw'[j % 2] if fr.part.get((x + lee * j, y)) != 'face' else out[x, y]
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
    S = sail(h, fr); d = fr.dir; nx, ny = fr.neck; body = off(fr, level); lee = -1 if S['a'] < 0 else 1; lean = max(-1, min(1, S['a'] / 30)); keep = kept_(fr); free = lambda P: {p: c for p, c in P.items() if p not in keep}
    if level > 3: body = comb(body, fr, WIND if abs(S['a']) < 30 else lee, h.t, S['calm'] > .5)
    cx, hw = {'down': (nx + .5, 4.6), 'up': (nx - .5, 4.6)}.get(d, (nx + fr.back * 1.5, 2.6))
    if d == 'up' : cx = nx - .5
    sheet = flown(S, level, cx, ny + 1, hw); ends = {}
    ahead_ = fr.back * lee < 0
    for n, up, ph in CUT[level]['ends']: ends = {**inked(ribbon(S, (cx + lean * (hw + .5)) if not fr.back else nx + lean * 3, ny + (up < 0) - .6, n * (.8 if ahead_ else 1), up - 26 * ahead_, ph, ny - 3)), **ends}
    if d == 'down':
        F = {(x + nx + 1, y + ny + 10): c for (x, y), c in FRONT[level].items()}
        if S['a'] > 25: F = {(2 * nx - x + 1, y): c for (x, y), c in F.items()}
        return finish(Look(body, {**ends, **inked(sheet)}, free(F)))
    P = {q: c for q, c in inked(sheet).items() if c != 'k' or q in sheet or not (fr.part.get(q) == 'cloth' and q[1] <= ny + 1)}
    if d == 'up' or ahead_: return finish(Look(body, {}, free({**P, **ends})))
    return finish(Look(body, ends, free(P)))
def tumbled(h, fr, level): h.mem['fresh'] = 60 * h.f; return Look(dict(fr.px))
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
def struck(c, h, level, move):
    a = LIGHT[move][1]; h.mem['whip'] = (h.t, a // 2, move in ('l3', 'heavy', 'heavy2'), -h.f if move == 'l2' else h.f)
def rise(c, h, level): h.set_level(level); yield
