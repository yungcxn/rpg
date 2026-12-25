"""morphfx.py: what flies, falls and is left behind while he changes, out of the picked clip's own run (body.py back), as clawfx.py's sheet: morphfx_<level>.png, .txt; tight.py
morphfx_1 morphfx_2 morphfx_3 after it. each strip starts with his change and goes on after it, round the spot he changed on, a picture 2 ticks; a coat's cloth has three
strips: 1 the red cape, 2 brown lined red (levels 2 to 4), 3 red lined brown (5).
in_*, back_*: air before him (blood, steam, earth), far behind him, leaves what of it is grass, ground and turf flat on the ground; in_cloth<n>, in_rags<n>: his coat, before and
behind him; dust<coat>: level 1's skin goes where it lies; skin<coat>: a skin in the air, its four quarter turns (levels 2, 3: thrown(), by the game); hide: from where he walks off; breath: the man's own once he stands"""
import body as him
import game
from game import *
import morph_moves as m
CELL, X0, Y0 = m.CELLS; WIDE = 78; LONGER = 70; KINDS = {1: 1, 2: 2, 3: 5}
def born(q, t, seen):                                # when what draws this came to be: its own first frame
    if isinstance(q[5], int): return q[5]
    return seen.setdefault(id(q[5]) if q[5] is not None and not q[3] or 'Show.run' == q[4] else (q[4], round(q[0])), t)
def parts(l, coat):                                  # -> {strip: {frame: px}}, frames counted from the start of its change
    F, at = m.filmed_(l, coat, LONGER); out = {}; seen = {}; keep = [q[5] for L in F for q in L]; alight = him.RAMPS_['turf']
    for t, L in enumerate(F):
        for row, _, part, flat, who, own, px in sorted(L, key=lambda q: q[:2]):
            if part in ('wolf', 'man', 'shadow') or not px: continue
            b = born((row, 0, part, flat, who, own), t, seen); n, t0 = ('in', 8) if b < at['lies'] else ('back', at['lies'])
            if type(own) is him.Skin or type(own) is him.Cloth and n == 'back': continue      # the game throws it: thrown(); a scrap that shows late, long after it lay
            if part == 'hide': k = 'hide'
            elif 'gone' in who: k = f'dust{coat}'
            elif type(own) is him.Cloth: k = f'{n}_{"rags" if row < m.Y else "cloth"}'
            elif flat: k = None; [out.setdefault(f'{n}_{"turf" if c in "gl" else "ground"}', {}).setdefault(t - t0, {}).__setitem__(q, c) for q, c in px.items()]
            else: k = f'{n}_{"leaves" if getattr(own, "ramp", "") == alight else "far" if row < m.Y else "air"}'
            if n == 'back' and k == 'back_air' and b >= at['free'] and type(own).__name__ == 'Puff': k = 'breath'
            if k: out.setdefault(k, {}).setdefault(t - t0, {}).update(px)
    return out
def turned(px, k): return {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in px.items()}
def rows(l):
    P = {c: parts(l, c) for c in m.COATS}; strip = lambda d: [(d.get(i, {}), 2) for i in range(max(d) + 1)]
    for k in P[1]:
        if 'cloth' in k or 'rags' in k: yield from ((f'{k}{i}', strip(P[c][k])) for i, c in KINDS.items())
        elif k[:4] != 'dust': yield k, strip(P[1][k])
    if l == 1: yield from ((f'dust{c}', strip(P[c][f'dust{c}'])) for c in m.COATS)
    for c in m.COATS:
        him.COAT[0] = c; s = him.fold(2); him.COAT[0] = 1; yield f'skin{c}', [(turned(s, k), 2) for k in range(4)]
def merged_(fr):                                     # equal pictures in a row are one that stands longer
    out = []
    for px, n in fr:
        if out and out[-1][0] == px and out[-1][1] + n < 256: out[-1][1] += n
        else: out.append([px, n])
    return out
def sheet(l):
    R = [(n, merged_(fr)) for n, fr in rows(l)]; size = (max(len(fr) for _, fr in R) * CELL, len(R) * CELL); I = {}; out = []; bad = 0
    [os.remove(p) for p in glob.glob(f'{GAME}/morphfx_{l}*.png')]
    for r, (n, fr) in enumerate(R):
        left = min(x for px, _ in fr for x, _ in px)
        for i, (px, ticks) in enumerate(fr):
            for (x, y), c in px.items():             # the store takes 80 px: a wide one lies in pieces beside each other
                if not (0 <= x + X0 < CELL and 0 <= y + Y0 < CELL): bad += 1; continue
                e = ('', '_b', '_c', '_d')[(x - left) // WIDE]
                if e not in I: im = Image.new('RGBA', size); I[e] = im, im.load()
                I[e][1][i * CELL + x + X0, r * CELL + y + Y0] = RGB[c] + (255,)
            out.append(f'{n} right {i} ticks {ticks}')
    for e, (im, _) in I.items(): im.save(f'{GAME}/morphfx_{l}{e}.png')
    open(f'{GAME}/morphfx_{l}.txt', 'w').write('\n'.join(out) + '\n'); print(l, len(R), 'strips', len(out), 'pictures', sorted(I), bad, 'px past a cell', {n: sum(t for _, t in fr) for n, fr in R if n[-1] not in '2345'})
def thrown(l):                                       # the skin's own way: born at tick, round his feet, then a frame each
    F, at = m.filmed_(l, 1, LONGER); S = [(t, q[5]) for t, L in enumerate(F) for q in L if type(q[5]) is him.Skin]
    if S: s = S[0][1]; print(l, 'skin thrown at tick', 2 * (S[0][0] - 8), 'gone at', 2 * (S[-1][0] - 8), 'lies', s.lie, 'ends at', round(s.x - m.X, 1), round(s.y - m.Y, 1), 'v', s.vx, s.vy, 'turns', s.spin)
if __name__ == '__main__':
    import glob
    for l in map(int, sys.argv[1:] or (1, 2, 3)): sheet(l); thrown(l)
