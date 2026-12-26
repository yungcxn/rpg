# furrow_moves.py: the pieces the plough's furrow and its wheat are laid of, by its own level, for game.py; furrow.py lay() says where. right: a furrow that runs across the screen, down: one that runs up and down it
# bed0 1 2 3: 8 px of the open furrow, beda: its near end (left, top), bedb: its far end; first frame open, then six of the grass closing. origin: its first px, the furrow's middle
# clod0 1 2 3, cloda, clodb: a sod turning over, WIDE[level][v] px of the way long: TURNS frames, the last lies; then two that rattle (heavy held), then six fading
# wheat0 1 2: a tuft, LONG px wide, frame = height * 11 + lean (HIGH, LEANS); fresh0 1 2: just shot up, its ears white, by height; tips0 1: pressed up through the bare earth, by height 1..7, two flickers each;
# dead0 1 2: withered, by height * 8 + stage: 4 of bending over, 4 of falling apart. origin: the middle of its foot
from game import *
import plough as K, ploughwheat as W
from scene import noise2, soft
D = .6; WIDE = {1: (6, 8, 9, 11), 2: (8, 10, 12, 14), 3: (6, 8, 9, 11)}; LONG = {1: 9, 2: 9, 3: 10}; LEANS = tuple(4.6 * i for i in range(-5, 6)); DEEP = {1: 3.2, 2: 3.8, 3: 2.2}
HIGH = {1: (2, 4, 6, 8, 10), 2: (2, 4, 6, 8, 10, 12, 14), 3: (2, 4, 6, 8, 10, 12, 14, 16)}; FRESH = {L: (*h, h[-1] + 3, h[-1] + 6, h[-1] + 9, h[-1] + 13) for L, h in HIGH.items()}; DEAD = {1: (3, 6, 9), 2: (4, 8, 12), 3: (4, 9, 14)}; LIFE = (26, 21, 16, 11, 6, 2)
NAMES = ('bed0', 'bed1', 'bed2', 'bed3', 'beda', 'bedb', 'clod0', 'clod1', 'clod2', 'clod3', 'cloda', 'clodb', 'wheat0', 'wheat1', 'wheat2', 'fresh0', 'fresh1', 'fresh2', 'tips0', 'tips1', 'dead0', 'dead1', 'dead2')
ONLY = {n: ('right', 'down') if n[0] in 'bc' else ('right',) for n in NAMES}
def bed(L, v, f):
    h0 = DEEP[L]; seed = {'a': 5, 'b': 6}.get(v) or int(v) * 11 + 1; px = {}
    for i in range(8):
        e = i if v == 'a' else 7 - i if v == 'b' else 9; w = min(1, (e + 1) / 6) ** .6; h = h0 * w * (1 if f == 'right' else 1.25)
        if f == 'right':
            t, b = round(-h - 1.4 * noise2(i // 2, 1, seed)), round(h); px[i, t - 1] = 'g'; px[i, b + 1] = 'w' if noise2(i, 2, seed) > .4 else 'g'
            for q in range(t, b + 1): px[i, q] = 'k' if q == t else ('o' if noise2(i // 2, q, seed) > .88 else 'u') if q == t + 1 and h > 1.5 else ('w' if noise2(i // 2, q, seed) > .3 else 'u') if q <= t + max(1, h * .7) and h > 1.5 else 'w' if noise2(i // 3, q, seed + 5) > .86 else 'k'
        else:                                        # the light comes from the left: its right wall catches it
            l, r = round(-h - 1.4 * noise2(i // 2, 1, seed)), round(h); px[l - 1, i] = 'g'; px[r + 1, i] = 'w' if noise2(i, 2, seed) > .4 else 'g'
            for q in range(l, r + 1): px[q, i] = 'k' if q < l + 2 or e == 0 else ('o' if noise2(i // 2, q, seed) > .8 else 'u') if q == r and h > 1.5 else ('u' if noise2(q, i // 2, seed) > .6 else 'w') if q >= r - max(1, h * .5) and h > 1.5 else 'w' if noise2(q, i // 3, seed + 5) > .8 else 'k'
    return px
def faded(px, seed, k): return {q: c for q, c in px.items() if soft(q[0], q[1] * 2, seed) < k}
K_SOD = W.OldSod
class _C:
    def burst(s, *a, **k): pass
def turning(L):                                      # the angles it goes through, a frame each
    o = K.Sod(0, 7, 0, 8, 1); o.to = 180; out = []
    while o.a != o.to: o.step(_C()); out.append(o.a)
    return out
TURNS = len(turning(1))
def clod(L, v, f, a):
    seed = {'a': 13, 'b': 27}.get(v) or 7 * int(v) + 3; n = WIDE[L][{'a': 1, 'b': 1}.get(v) or int(v)]; h = DEEP[L]
    if f == 'right':
        lies = a >= 148; o = (K_SOD if lies else W.Sod)(-3 * (lies and v != 'a'), n - 1 + 3 * (lies and v != 'b'), h, (2 * h + 2) / D, seed, a); q = o.cell(0)
        if a >= 148:                                 # ploughwheat.py Sod: they thin out to both ends of the furrow; where two meet they are equally long
            far = max((y for _, y in q), default=0) or 1; out = {}
            for (x, y), c in q.items():
                if not 0 <= x < n: continue
                meet = min(1, min(x if v != 'a' else 9, n - 1 - x if v != 'b' else 9) / 3); e = x if v == 'a' else n - 1 - x if v == 'b' else 30; rim = min(1, max(0, e + 1.5 + 3 * noise2(x // 2, seed, 21)) / 11) ** .8; to = far * rim * (.42 + .72 * lerp(.6, soft(x * 1.2, seed * 7, 22), meet)); up = round((1.6 * soft(x * .9, seed, 23) - .4) * meet)
                if y <= to and not (noise2(x, y, 24) > .8 and y > to - 1.5): out[x, y - up] = 'w' if c == 'g' else c
            q = out
        q = {(x, y + round(h)): c for (x, y), c in q.items()}
        if a > 150: shade = {(x + i, y + j): 'g' for x, y in q for i, j in ((1, 1), (2, 1), (1, 2)) if (x + i, y + j) not in q and x + i < n + 2 * (v == 'b')}; return {**shade, **K.under_ink(q)}
        return ink(q) if a > 12 else q
    m = max(4, round(n * D)); R = math.radians(a); ca, sa = math.cos(R), math.sin(R); px = {}; far = (2 * h + 2) / D * .72; lies = a > 150
    for y in range(m):
        e = min(y if v == 'a' else 9, m - 1 - y if v == 'b' else 9); l = far * (.55 + .7 * soft(y * 1.2, seed * 3, 22)) * min(1, (e + 2) / 5)
        for i in range(int(l * 2) + 1):
            u = i / 2; x = round(h * 1.25 + 1 - u * ca); z = round(u * sa + (1.6 * soft(y * .9, i * .3, 23) if lies else 0)); g = u / l; k = soft(int(u * 1.3), y + seed * 5, seed)
            if lies and noise2(x, y, 24) > .8 and u > l - 1.5: continue
            px[x, y - z] = ('u' if k > .42 else 'w') if g < .3 else 'o' if g < .45 and k > .7 else 'k' if k < .2 else 'w' if k < .66 or g > .8 else 'u'
    if lies: shade = {(x + i, y + j): 'g' for x, y in px for i, j in ((1, 0), (2, 1), (1, 1)) if (x + i, y + j) not in px and y + j < m + (v == 'b')}; return {**shade, **{(x, y + 1): 'k' for x, y in px if (x, y + 1) not in px and (y + 1 < m or v == 'b') and noise2(x // 2, y) > .2}, **px}
    return ink(px) if a > 12 else px
def stalks(L, v, h, lean, state='', stage=0):        # ploughwheat.py Field.flat, a tuft of it: the dark between, then stalk by stalk, the ear, its ink no further than its own foot
    q0 = W.WHEAT[L]; n = LONG[L]; step = q0['step']; px = {}; todo = []; dry = state == 'dead' and stage > 0; bent = stage / 3 if state == 'dead' else 0
    m = lambda c: W.DRY.get(c, c) if dry else c; sway = lambda x: lean + 22 * (noise2(x, 0, v * 9 + 1) - .5) * (state not in ('fresh', 'tips')) + (48 + 34 * noise2(x, 77 + v)) * bent * (1 if noise2(x // 2, 78 + v) > .5 else -1)
    for x in range(n):
        q = noise2(x, 0, v * 9 + 1); a = sway(x); H_ = h * (.74 + .52 * soft(x * 1.1, v * 9, v + 3) + .3 * (q - .5)) * (1 - .12 * bent)
        for j in range(round(H_ * .55)): px[x + round(math.sin(math.radians(a * .5)) * j), -j] = q0['dark'] if noise2(x, j // 3, 5 + v) > .22 else 'u' if L < 3 else 'n'
        if (x + round(noise2(x // step, v, 8) * (step - 1))) % step == 0: todo.append((noise2(x, v, 6), x, H_, a, q))
    for _, x, H_, a, q in sorted(todo):
        at = lambda j: (round(x + math.sin(math.radians(a * min(1.4, j / max(1, H_)))) * j), round(-math.cos(math.radians(a * min(1.4, j / max(1, H_)))) * j)); stem = q0['stem'][int(q * 97) % 3]; r = round(H_); E = 2 if state == 'tips' or bent > .6 else 0 if h < 3 else q0['ear']; s = 1 if a >= 0 else -1
        for j in range(r): px[at(j)] = m(stem if j < H_ * .7 else 'o') if bent < .5 else 's' if (j + x) % 3 and j > 1 else 'o'
        ear = {}
        for j in range(E):
            X, Z = at(r + j); ear[X, Z] = m('W' if state == 'fresh' or state == 'tips' and stage else 's'); ear[X + s, Z] = m('s' if j % 2 and L > 1 else 'o')
            if L == 3 and j % 2: ear[X - s, Z - 1] = m('o')
        for X, Z in list(ear):
            for i, j in ((-1, 0), (1, 0), (0, 1)): (X + i, Z + j) in ear or px.__setitem__((X + i, Z + j), q0['dark'])
        px.update(ear)
        if E > 1: X, Z = at(r + E); px[X, Z] = m(q0['awn']); L > 1 and px.setdefault((X + s, Z - 1), m('o'))
    g = ink(px); return {(x - n // 2, y): c for (x, y), c in g.items() if (x, y) in px or 0 <= x < n or y < -h * .8}
def moves(name, f, level):
    v = name[-1]; L = level; F_ = lambda px: Frame({'': px or {(0, 0): 'k'}})
    if name[:3] == 'bed': p = bed(L, v, f); return [F_(p), *(F_(faced_) for l in LIFE for faced_ in (faded(p, 3, l / 30 * 1.15),))]
    if name[:4] == 'clod': p = clod(L, v, f, 180); return [*(F_(clod(L, v, f, a)) for a in turning(L)), F_(clod(L, v, f, 174)), F_(clod(L, v, f, 186)), *(F_(faded(p, 9, l / 30 * 1.3)) for l in LIFE)]
    v = int(v)
    if name[:5] == 'wheat': return [F_(stalks(L, v, h, a)) for h in HIGH[L] for a in LEANS]
    if name[:5] == 'fresh': return [F_(stalks(L, v, h, 0, 'fresh')) for h in FRESH[L]]
    if name[:4] == 'tips': return [F_(stalks(L, v, h, 0, 'tips', k)) for h in range(1, 8) for k in (0, 1)]
    out = []
    for h in DEAD[L]:
        out += [F_(stalks(L, v, h, 0, 'dead', k)) for k in range(4)]; p = stalks(L, v, h, 0, 'dead', 3); out += [F_({q: c for q, c in p.items() if soft(q[0], q[1], 7) < k}) for k in (.75, .55, .38, .22)]
    return out
