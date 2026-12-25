"""clawfx.py: what the claws leave, out of the picked clips' own drawing (claws.py gash, lone, crater, rakes), as a sheet like game.py's: scratch/wolf/game/
clawfx_<level>.png, .txt; tight.py clawfx_1 clawfx_2 clawfx_3 after it. each stands on the point it is made at. pressed and furrow_*: flat on the ground,
their last 8 pictures close them again; what is green in them is a layer of its own, turf (its right half turffar), for ground that grows some. claw: how the 1st to 6th sticks in a foe; spin<j>, stand<j>: claw j in the air, turning, and in the turf"""
from game import *
import claws
CELL, X0, Y0 = 208, 104, 124                         # as bone's: the widest crater
from types import SimpleNamespace as NS
CUTS = dict(cut_low=(2, 1), cut_mid=(-18, 1.05), cut_top=(70, 1.25), cut_last=(-58, 1.25), cut_fall=(90, 1.2), cut_swat=(40, 1.2), torn=(28, 1.5), torn_up=(90, 1.5))
def tape():                                          # a stage that only keeps what is drawn on it
    got = []; c = NS(t=0, each=[], burst=lambda *a, **k: None, jolt=0, stop=0); sc = NS(put=lambda cell, x, y, **k: got.append((cell.px, x, y)), flat=lambda cell, x, y: got.append((cell.px, x, y)))
    def shot(t):
        got.clear(); [d(sc, t) for d in c.each]; o = {}
        for px, x, y in got: o.update({(a + round(x), b + round(y)): v for (a, b), v in px.items()})
        return o
    return c, shot
def gone(px, seed): return [(px, 52)] + [(claws.eroded(px, (k + 1) / 9, seed), 4) for k in range(8)]
def shots(c, shot, n): return [(shot(t), 2) for t in range(n)]
def rows(l):
    foe = NS(x=0, y=-2, high=0, lift=0)
    for n, (ang, size) in CUTS.items():
        c, shot = tape(); claws.gash(c, foe, ang, l, size * ((1, 1.15, 1.35)[l - 1] if n[0] == 't' else 1)); yield n, 'right', shots(c, shot, 7)
    turned = [28, 62, 8, 40, 50, 20]; yield 'claw', 'right', [(claws.lone(l, i % 3, a, .8), 2) for i, a in enumerate(turned)]
    for j in range(3):
        yield f'spin{j}', 'right', [(claws.lone(l, j, a), 2) for a in range(0, 360, 45)]; yield f'stand{j}', 'right', [(claws.lone(l, j, a), 2) for a in (120, 90, 60)]
    for h, r in enumerate((16, 24, 33 + 3 * l)):
        c, shot = tape(); claws.crater(c, 0, 0, r, l, h); px = {}; first = shot(0)
        marks = [d for d in c.each[:1]]; more = c.each[1:]; c.each[:] = marks; yield f'pressed{h}', 'right', gone(shot(0), h * 7)
        if more: c.each[:] = more; yield f'horns{h}', 'right', shots(c, shot, 7)
    reach = (25, 30, 38)[l - 1]
    for n, a, b in (('furrow_low', 8, reach + 6), ('furrow_top', 14, reach + (10, 14, 34)[l - 1]), ('furrow_last', 10, reach + (6, 10, 30)[l - 1])):
        px = {(q + a, v + 3): w for (q, v), w in claws.gouges(b - a, l, a % 41).items()}; yield n, 'right', gone(px, a)
        for f, s in (('down', 1), ('up', -1)): yield n, f, gone({(round(v), round(q * .75) * s): w for (q, v), w in {(q, v - 3): w for (q, v), w in px.items()}.items()}, a)
def sheet(l, rows=rows, name='clawfx'):
    R = list(rows(l)); size = (max(len(fr) for *_, fr in R) * CELL, len(R) * CELL); im, more, turf, turf_far = I = [Image.new('RGBA', size) for _ in 'abcd']; P = [i.load() for i in I]; out = []; bad = 0
    for r, (n, f, fr) in enumerate(R):
        wide = max((max(a for a, _ in px) - min(a for a, _ in px) + 1 for px, _ in fr if px), default=0) > 78      # the store takes 80 px: its right half is a layer of its own, far
        for i, (px, ticks) in enumerate(fr):
            for (x, y), c in px.items():
                if 0 <= x + X0 < CELL and 0 <= y + Y0 < CELL: P[(wide and x > 0) + 2 * (c == 'g' and n[:4] in ('pres', 'furr', 'dent', 'skid', 'tren'))][i * CELL + x + X0, r * CELL + y + Y0] = RGB[c] + (255,)
                else: bad += 1
            out.append(f'{n} {f} {i} ticks {ticks}')
    [i.save(f'{GAME}/{name}_{l}{e}.png') for i, e in zip(I, ('', '_far', '_turf', '_turffar'))]; open(f'{GAME}/{name}_{l}.txt', 'w').write('\n'.join(out) + '\n'); print(l, len(R), 'rows', len(out), 'pictures,', bad, 'px past a cell')
    lawn = grass(104, 52); look = Image.new('RGB', (9 * 104, len(R) * 52)); view = Image.alpha_composite(Image.alpha_composite(im, more), Image.alpha_composite(turf, turf_far))
    for r in range(len(R)):
        for i in range(9): look.paste(lawn, (i * 104, r * 52)); cut = view.crop((i * CELL + 52, r * CELL + 86, i * CELL + 156, r * CELL + 138)); look.paste(cut, (i * 104, r * 52), cut)
    look.save(f'{GAME}/../{name}_look_{l}.png')
if __name__ == '__main__': [sheet(l) for l in (1, 2, 3)]
