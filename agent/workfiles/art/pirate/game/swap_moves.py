# swap_moves.py export <level> | prove [level] | joins | look [level]: the change of weapon as the game takes it: 20 frames of swap.py's way c
# (its frames 5 to 24), right and down px for px as picked, up drawn here -> scratch/pirate/game/swap/ (what lies where: swap.txt)
import os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')]
import game, swap
from game import *
FROM, N, ON, TAIL, TICKS = 5, 20, 19, 2, 2           # the first picked frame kept, how many, the one with the next hat on, the pool's frames past him
HATS_ = swap.ORDER; F = Front; DIR = os.path.join(GAME, 'swap'); SEED = 21; UP_LIFT = 1; MID = 32
swap.AT['up'] = 80; swap.REST['up'] = F(legs=((-.5, 0, ''), (.5, 0, '')))
def up_keys():                                      # the front's keys from behind: the same deed, his sword hand on the right, the bow goes away from us
    lg = ((-1, 0, ''), (1, 0, '')); wide = ((-2, 0, ''), (2, 0, '')); lt = ('to', -14, -10, -15, -8); out_ = ('to', -15, -13, -15, -10); no = (0, 0, '')
    return [(F(sink=.6, head=(0, 1), arms=(no, ('to', 8, -17, 13, -9)), legs=lg), 5), (F(sink=0, x=-1, arms=(no, ('to', 14, -18, 13, -10)), legs=lg, plait=(0, -1)), 3),
        (F(sink=1, x=1, head=(2, 1), arms=(lt, ('to', 16, -8, 13, -9)), legs=wide, tail=(3, 3), lift=2, open=1, bow=.9), 4), (F(sink=1, x=1, head=(2, 2), arms=(out_, ('to', 13, -4, 12, -8)), legs=wide, tail=(4, 4), lift=3, wave=2, open=1, bow=1), 2), (F(sink=1, x=1, head=(2, 2), arms=(out_, ('to', 11, -3, 12, -8)), legs=wide, tail=(3, 4), lift=3, wave=4, open=1, bow=1), 3),
        (F(sink=1, head=(1, 1), arms=(lt, ('to', 16, -9, 13, -9)), legs=wide, tail=(2, 2), lift=1, open=1, bow=.5), 3), (F(sink=0, arms=(no, ('to', 12, -18, 13, -10)), legs=lg, plait=(1, -1)), 3), (F(sink=1.2, head=(0, 1), arms=(no, ('to', 8, -17, 13, -9)), legs=lg, plait=(-1, 1)), 2), (F(sink=.8, head=(0, 1), arms=(no, ('to', 8, -16, 13, -9)), legs=lg), 1), (swap.REST['up'], 4)]
def bent(level, q):                                 # bowed, from behind: the head goes down before the collar, the round back closes over it and leans to the hat, the coat's tail comes up off straight legs
    P = picked(level, 'down'); q = copy.copy(q); q.lift = round(q.lift); s, x, b = q.sink, round(q.x), q.bow; r = round(min(1, s)); top = -13 + r + round(b); out_, coat = {}, {}; hem = -4 - q.lift
    hx, hy = round(q.head[0]) + x, round(q.head[1] + s); lay(out_, ink(move(back()['hair'], hx, hy)))
    for sd in (-1, 1): lay(coat, {p: c for p, c in move(side(P, 'up', 'coat', sd), 0, r).items() if p[1] < hem + 1})
    lay(coat, panel(level, q, s)); coat = {p: 'w' if level == 2 and c == 's' and p[1] > -5 else c for p, c in coat.items() if p[1] >= -7}
    for y in range(top, -6):                        # the back: narrow at the neck, round over the shoulders, the creases run from the arm that reaches to the waist
        v = y - top; w = (4, 7, 8, 9, 9)[min(4, v)]
        for a in range(-w, w): coat[a, y] = 'w' if v == 1 and abs(a + .5) < 4 or a > w - 3 or v > 1 and a in (4 - v, -7 + v // 2) else 'r'
    coat = {(a + (round(b * 2 * min(1, (-4 - y) / 6)) if y < -4 else 0), y): c for (a, y), c in coat.items()}; legs = {}
    for i in (0, 1): lay(legs, leg((-1, 1)[i], 'up', q.legs[i], s))
    coat = {**legs, **ink(coat)}
    for i in (0, 1): lay(coat, flung(level, (-1, 1)[i], q.arms[i], s))
    if level == 3: coat.update({(a + v * (1 if a > 0 else -1), top + 1 + v): 's' for a in (-8, -7, 8, 9) for v in (0, 1)})      # the gold on his shoulders
    lay(out_, move(ink(coat), x, 0)); return sound(tidy(ink(out_))).px
def body_px(f, level, hatname, p):
    p = copy.copy(p); p.i = 0
    if f == 'up' and p.bow > .2: return bent(level, p)
    if f == 'up': p.bow, p.lift = 0, round(p.lift)
    return drawn(f, level, hatname, p).px
class Still:                                        # a stage that keeps nothing: only the poses, the hat and the water are wanted
    def __init__(s): s.acts = []; s.burst = s.bit = lambda *a, **k: None
class Taker(swap.Man):                              # way c run dry; from behind it runs as the front mirrored, UP_LIFT px lower, with the keys above
    def go(s, keys): return super().go(keys if s.view != 'up' else [(p, n, h) for (p, n), (_, _, h) in zip(up_keys(), keys)])
    def head(s):
        if s.view != 'up': return super().head()
        p = s.p; return -round(p.head[0]) - round(p.x), round(p.head[1]) + round(p.sink) + UP_LIFT
HAND, LOOSE = swap.hand_, swap.loosehat
def up_hand(m): a = m.p.arms[1]; return math.floor(a[1] + .5) + round(m.p.x), math.floor(a[2] + m.p.sink + .5)
def hand_(m): x, y = HAND(m) if m.view != 'up' else up_hand(m); return (x, y) if m.view != 'up' else (-1 - x, y + UP_LIFT)
def loosehat(name, view): px, m = LOOSE(name, view); return (px, m) if view != 'up' else ({(-x, y): c for (x, y), c in px.items()}, (-1 - m[0], m[1]))
swap.hand_, swap.loosehat = hand_, loosehat
class Shot: pass                                    # a frame: p, hat on his head or None, hand, loose (px round its middle, place) or None, pool (k, t, place) or None
def at_level(level): swap.LEVEL = level; LOOSE.cache_clear()
def shots(f, level, old, new, n=N):
    at_level(level); m = Taker(Still(), f); m.p, m.hat = swap.REST[f], old; out_ = []; kept_ = []; real = swap.pool; swap.pool = lambda k, t, seed: (kept_.append((k, t)), real(k, t, seed))[1]
    for _ in swap.way_c(m.c, m, new):
        s = Shot(); s.p, s.hat, s.loose, s.pool = m.p, m.hat, None, None; s.hand = up_hand(m) if f == 'up' else hand_(m) if f == 'down' or m.p.near else None
        if m.over: px, x, y = m.over[0]; s.loose = (px, x, y) if f != 'up' else ({(-a, b): c for (a, b), c in px.items()}, -1 - x, y - UP_LIFT)
        if m.under: _, x, y = m.under[0]; s.pool = (*kept_[-1], (x, y) if f != 'up' else (-1 - x, y - UP_LIFT))
        m.over, m.under = [], []; out_.append(s)
    swap.pool = real; return out_[FROM:FROM + n]
FIST_ = ink({(x, y): 'o' if y < 1 else 'u' for x in (-1, 0) for y in (-1, 0, 1)})
def shown_(f, level, s, seed=SEED, body=True):      # a frame laid together: the pool, him, the loose hat, the fist
    out_ = {}
    if s.pool: lay(out_, move(swap.pool(s.pool[0], s.pool[1], seed), *s.pool[2]))
    if body: lay(out_, body_px(f, level, s.hat, s.p))
    if s.loose: lay(out_, move(*s.loose))
    if s.loose and body: lay(out_, move(FIST_, s.hand[0] + (f == 'up'), s.hand[1]))
    return out_
def look(level=2, k=4, only=None, cols=None, name='look'):
    cols = cols or [-1, *range(N + TAIL), 99]; pairs = [(h, HATS_[(i + 1) % 5]) for i, h in enumerate(HATS_)]; fs = ('right', 'down', 'up'); pairs = pairs if only is None else pairs[only:only + 1]
    w, h = 72, 46; im = Image.new('RGB', (w * len(cols), h * len(pairs) * 3)); g = grass_(w * len(cols), h * 3 * len(pairs))
    for r, ((a, b), f) in enumerate((q, f) for q in pairs for f in fs):
        S = shots(f, level, a, b, N + TAIL)
        for c, i in enumerate(cols):
            px = {}
            if 0 <= i < N + TAIL: px = shown_(f, level, S[i], body=i < N)
            if not 0 <= i < N: rest_ = drawn(f, level, a if i < 0 else b, Front() if f == 'up' else Pose()).px; lay(px, rest_)
            paint(g, Cell(px), c * w + 36, r * h + 36, shade=False)
    im.paste(g); im.resize((im.width * k, im.height * k), 0).save(f'{DIR}/{name}.png'); print(im.size)
def put_cell(p, px, c, r, x0, y0, what):
    for (x, y), v in px.items(): assert 0 <= x + x0 < CELL and 0 <= y + y0 < CELL, what; p[c * CELL + x + x0, r * CELL + y + y0] = RGB[v] + (255,)
def picture(cols, rows_): im = Image.new('RGBA', (cols * CELL, rows_ * CELL)); return im, im.load()
def export(level):                                  # body: a row a facing, 19 bare frames, then the last one once a hat; hat: a row a hat and facing, its middle at 32, 32
    im, p = picture(ON + 5, 3); im2, p2 = picture(ON, 15); marks, places = [], []; bodies, hats, tiles, wet = {}, {}, 0, set(); say = lambda h: f'{h[0] + X0},{h[1] + Y0}'
    for r, f in enumerate(FACINGS):
        for h, name in enumerate(HATS_):
            S = shots(f, level, name, name, N + TAIL)
            for i, s in enumerate(S[:N]):
                assert (s.hat is None) == (i < ON) and (s.loose is None or i < ON); c = i if i < ON else ON + h
                if s.pool: wet.add((f, say(s.pool[2])))
                if h == 0 or i == ON: px = body_px(f, level, s.hat, s.p); put_cell(p, px, c, r, X0, Y0, (f, i)); bodies.setdefault(frozenset(px.items()), (f, c))
                if h == 0: marks.append(f'swap {f} {i} ticks {TICKS} hand {say(s.hand)} - off {say(hands(f, level, s.p)[1])} -')
                if i == ON: continue
                if s.loose: q = s.loose[0]; put_cell(p2, q, i, h * 3 + r, MID, MID, (name, f, i)); hats.setdefault(frozenset(q.items()), (name, f, i))
                places.append(f'{name} {f} {i} {"old" if i < 9 else "new"} at {say(s.loose[1:]) if s.loose else "-"}')
    im.save(f'{DIR}/body_{level}.png'); im2.save(f'{DIR}/hat_{level}.png'); assert len(wet) == 3
    open(f'{DIR}/body_{level}_marks.txt', 'w').write('\n'.join(marks) + '\n'); open(f'{DIR}/hat_{level}_marks.txt', 'w').write('\n'.join(places) + '\n')
    box = lambda k: -(-(max(x for (x, _), _ in k) - min(x for (x, _), _ in k) + 1) // 16) * -(-(max(y for (_, y), _ in k) - min(y for (_, y), _ in k) + 1) // 16)
    print('level', level, len(bodies), 'bodies', sum(boxed(dict(k)) for k in bodies), 'tiles,', len(hats), 'hat pictures', sum(map(box, hats)), 'tiles')
    if level > 1: return
    im, p = picture(N + TAIL, 2); lines = [f'place {f} {at}' for f, at in sorted(wet)]
    for i, s in enumerate(S): put_cell(p, swap.pool(*s.pool[:2], SEED), i, 0, MID, MID, i); lines.append(f'pool {i} ticks {TICKS} open {s.pool[0]:.3f}')
    put_cell(p, FIST_, 0, 1, MID, MID, 'fist'); im.save(f'{DIR}/pool.png'); open(f'{DIR}/pool_marks.txt', 'w').write('\n'.join(lines) + '\n')
def read_cell(im, c, r, x0, y0): p = im.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL)); q = p.load(); return {(x - x0, y - y0): stage.BACK[q[x, y][:3]] for x in range(CELL) for y in range(CELL) if q[x, y][3]}
def prove(level):                                   # swap.py's own film, untouched, against the same film with him laid together from the exported files
    import importlib.util; spec = importlib.util.spec_from_file_location('swap_clean', os.path.join(MINE, 'swap.py')); clean_ = importlib.util.module_from_spec(spec); spec.loader.exec_module(clean_); clean_.LEVEL = level; want = clean_.film(clean_.way_c); at_level(level)
    body_, hat_, pool_ = (Image.open(f'{DIR}/{n}.png') for n in (f'body_{level}', f'hat_{level}', 'pool')); xy = lambda t: tuple(int(a) - b for a, b in zip(t.split(','), (X0, Y0)))
    hand = {(w[1], int(w[2])): xy(w[6]) for w in map(str.split, open(f'{DIR}/body_{level}_marks.txt'))}; place = {(w[0], w[1], int(w[2])): w[5] for w in map(str.split, open(f'{DIR}/hat_{level}_marks.txt'))}; wet = {w[1]: xy(w[2]) for w in map(str.split, open(f'{DIR}/pool_marks.txt')) if w[0] == 'place'}
    class Laid(swap.Man):
        part = None
        def draw(s, sc):
            if s.part is None: return super().draw(sc)
            i, old, new = s.part; f = s.view; r = FACINGS.index(f); name = old if i < 9 else new; at = place.get((name, f, i), '-')
            sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / 12) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y); put = lambda px, x, y, z: sc.put(Cell(px, True), s.x + x, s.y, lift=-y, shadow=False, z=z)
            if s.under: put(Cell(s.under[0][0], True).px, *wet[f], -.5)
            put(read_cell(body_, i if i < ON else ON + HATS_.index(new), r, X0, Y0), 0, 0, .5)
            if at != '-': put(read_cell(hat_, i, HATS_.index(name) * 3 + r, MID, MID), *xy(at), 1); put(read_cell(pool_, 0, 1, MID, MID), *hand[f, i], 1)
            s.over, s.under = [], []
    def way_c(c, m, new):
        old = m.hat
        for t, _ in enumerate(real(c, m, new)): m.part = (t - FROM, old, new) if FROM <= t < FROM + N else None; yield
        m.part = None
    real, man_ = swap.way_c, swap.Man; swap.Man = Laid; got = swap.film(way_c); swap.Man = man_; off = [sum(a != b for a, b in zip(p.convert('RGB').get_flattened_data(), q.convert('RGB').get_flattened_data())) for p, q in zip(want, got)]
    kept_ = [i * 37 + 7 + t for i in range(5) for t in range(FROM, FROM + N)]; print('level', level, 'kept frames', len(kept_), 'px off', sum(off[k] for k in kept_), ', whole film', len(off), 'frames px off', sum(off))
def joins():                                        # how far head, hat and feet go from standing into the first frame, out of the last, and the hat at most between two
    for f in FACINGS:
        far = []
        for level in (1, 2, 3):
            for a, b in zip(HATS_, HATS_[1:] + HATS_[:1]):
                S = shots(f, level, a, b); at_level(level); ma, mb = LOOSE(a, f)[1], LOOSE(b, f)[1]; hy = round(S[ON].p.head[1]) + round(S[ON].p.sink); hx = round(S[ON].p.head[0] + 12 * getattr(S[ON].p, 'lean', 0)); on = (mb[0] + hx, mb[1] + hy)
                gap = lambda p, q: max(abs(p[0] - q[0]), abs(p[1] - q[1])); seen_ = [s.loose[1:] if s.loose else None for s in S[:ON]] + [on]; far.append((gap(ma, seen_[0]), gap(mb, on), gap(seen_[ON - 1], on), max(gap(p, q) for i, (p, q) in enumerate(zip(seen_, seen_[1:])) if p and q and i != 8)))
        print(f, 'hat px: standing to first', max(v[0] for v in far), ', last to standing', max(v[1] for v in far), ', loose to on his head', max(v[2] for v in far), ', most between two frames', max(v[3] for v in far))
if __name__ == '__main__':
    a = sys.argv[1:]; os.makedirs(DIR, exist_ok=True); levels = [int(v) for v in a[1:]] or [1, 2, 3]
    if a[0] == 'export': [export(l) for l in levels]
    if a[0] == 'prove': [prove(l) for l in levels]
    if a[0] == 'joins': joins()
    if a[0] == 'look': [look(l, name=f'look_{l}') for l in levels]
