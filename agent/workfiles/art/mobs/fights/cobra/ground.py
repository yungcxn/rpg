# ground.py: what she leaves on the turf, what comes off her and her skin eaten once and twice, as cells: the film and the game's
# sheet both take the pools and the rags here
import math
from show import Cell, ink
import draw
A, B = 17, 7                                    # half a whole pool across and down
SHRUNK, BIG = .72, 1.65                         # once it had her; the one she runs out into
def pool(now, size, turn, t):                   # it turns slowly in itself, the gloss drifts
    a, b = A * now, B * now; px = {}
    for x in range(-34, 35):
        for y in range(-14, 15):
            u = math.atan2(y * 2.4, x); r = math.hypot(x / a, y / b) / (1 + (.13 if size < 1.1 else .06) * math.sin(3 * u + turn) + .08 * math.sin(5 * u + turn * 2))
            if r < 1.16: px[x, y] = 'k' if r > 1.02 else 'n' if r > .8 else 'p'
    for i in range(3):
        u = turn + i * 2.1 + t * .02; x, y = round(math.cos(u) * a * .45), round(math.sin(u) * b * .45); [px.__setitem__((x + j, y), 'i') for j in range(4) if px.get((x + j, y)) == 'p']
    return px
def blister(r):                                 # it swells to three of these, then it bursts
    px = {(i, -j): 'i' if j + i < r else 'p' for i in range(-r, r + 1) for j in range(r + 1) if i * i + j * j <= r * r + 1}
    px.update({(i, -j): 'k' for i in range(-r - 1, r + 2) for j in range(r + 2) if r * r + 1 < i * i + j * j <= (r + 1) ** 2 + 1}); px[-1, -r + 1] = 'W'; return px
def rag(w, tones, bow, i):                      # a strip of skin; i: how thick it is where
    px = {}
    for x in range(w):
        y0 = round(bow * math.sin(x / (w - 1) * math.pi) * 1.6); h = 1 if x in (0, w - 1) else 2 + (x * 3 + i) % 3 // 2
        for y in range(h): px[x - w // 2, y0 + y] = tones[2] if y == 0 and x < w - 3 else tones[0] if y == h - 1 and h > 2 else tones[1]
    return px
PALE, ROT, SKIN = ('u', 's', 'W'), ('n', 'p', 'i'), ('n', 'g', 'y')
def turned(px): return {(-y, x): v for (x, y), v in px.items()}
def down(px): low = max(y for _, y in px); return Cell({(x, y - low): v for (x, y), v in px.items()})
def press(thin): return {(i, j): 'g' for i in range(-5, 6) for j in range(-1, 2) if abs(i) + abs(j) * 2 < 7 and (not thin or j == 0)}
FLAT = ('wind', 'spit', 'low', 'hit')           # the poses whose skin is laid over the whole one: only what the poison ate
def skins():                                    # her stand whole a stage; the last rag hangs on, rotten, till she is bare
    F = {}
    for k in (1, 2):
        draw.KEEP[0] = 1
        for w in 'rdu':
            for n in ('walk1',) + FLAT:
                c = draw.eaten(Cell(ink(draw.fig(w, n).px)), k, w == 'd' and n in ('low', 'hit'), w == 'u'); F[n, w, k] = c.px
    draw.KEEP[0] = 2; return F
LEFT = 9                                        # px of the change a cheaper cut may leave out: a rim of green nobody sees
def laid(now, under):                           # the tiles the change needs, whole: no seam inside them
    new = [p for p, v in now.items() if under.get(p) != v]; assert not [p for p in under if p not in now]; best = None
    for w in range(1, 5):
        for h in range(1, 4):
            for x0 in sorted({x for x, _ in new}):
                for y1 in sorted({y for _, y in new}):
                    out = sum(not (x0 <= x < x0 + w * 16 and y1 - h * 16 < y <= y1) for x, y in new)
                    if out <= LEFT and (best is None or (w * h, out) < best[0]): best = (w * h, out), x0, y1, w * 16, h * 16
    _, x0, y1, w, h = best; return Cell({(x, y): v for (x, y), v in now.items() if x0 <= x < x0 + w and y1 - h < y <= y1})
def bones():                                    # what flies as the spine snaps
    head = {p: v for p, v in draw.bare('r').px.items() if p[1] < -26 and p[0] >= 2}; mx = sum(x for x, _ in head) // len(head); my = max(y for _, y in head)
    p = draw.P(); p.bone((-4, 1), (3, -2)); return Cell(ink({(x - mx, y - my): v for (x, y), v in head.items()})), Cell(ink(p.px))
def coil(): return Cell({p: v for p, v in ink(draw.bare('r').px).items() if p[1] >= -11})
def all_():
    F = {'fx_glob': draw.load()['fx_glob']}
    for n, now, size, t in (('pool1', 1, 1, 0), ('pool2', 1, 1, 60), ('small', .4, 1, 0), ('shrunk', SHRUNK, 1, 0), ('big', BIG, BIG, 0)): F[f'fx_{n}'] = Cell(pool(now, size, 1.2, t))
    for r in (1, 2, 3): F[f'fx_blister{r}'] = Cell(blister(r))
    for n, tones, i in (('pale', PALE, 0), ('rot', ROT, 1), ('skin', SKIN, 2)): px = ink(rag(9, tones, 1, i)); F[f'fx_{n}1'] = down(px); F[f'fx_{n}2'] = down(turned(px))
    F['fx_press'] = Cell(press(False)); F['fx_skull'], F['fx_rib'] = bones(); F['fx_coil'] = coil(); S = skins(); W = draw.load()
    for k in (1, 2):
        for w in 'rdu':
            F[f'fx_walk_{w}{k}'] = Cell(S['walk1', w, k])
            for n in FLAT: F[f'fx_{n}_{w}{k}'] = laid(S[n, w, k], W[f'{n}_{w}'].px)
    return F
