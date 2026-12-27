# blow_shapes.py: step 2's sheet of The One Blow: the mended shapes beside the old ones (cut out of shapes.png). prints name x0 y0 x1 y1 of every cell
from blow_look import *
from blow_fx import *
from blow_look import cell, sheet, black
M = lambda l, p, o=1.0: Open(l, p, Iron(l, o)).px
sh = lambda r=11: {(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}
def old(x0, y0, x1, y1): o = Image.open(f'{OUT}/shapes.png').crop((x0, y0, x1, y1)); i = o.resize((o.width // 5, o.height // 5), 0); i.name = 'old'; return i
def wait(l, r, w=130, h=78, t=20): B, F = still(l, r); S, D = dew(r) if l == 3 else ({}, {}); return cell(f'wait{l}', w, h, wind(t, r, -70, 70, -52, 30), S, sh(), B, M(l, STAND), F, D, at=(w // 2, h - 26))
def cut(l, L, w, f, k=1): return [(furrow(l, L, w, k), f + 14, -1)] + [(q, x + f + 14, y - 1 - u) for q, x, y, u in sorted(sods(L, w, k), key=lambda q: q[2])]
def blow(l, w=180, h=70): f = 52; return cell(f'blow{l}', w, h, *cut(l, (52, 84, 112)[l - 1], (9, 13, 17)[l - 1], f), sh(), (sh(9), f, 0), (burst(f'b{l}', l), f + 2, -9), (thrust(l, 20 + 6 * l, 7 + l), 24, -12), M(l, BLOW), (foe('crab', 0), f, 0), at=(24, h - 22))
def poke(l, n, p, f): return cell(n, 84, 54, sh(), (sh(9), f, 0), M(l, p), (foe('crab', 1, f > 0), f, 0), at=(28 if f > 0 else 56, 46))
def rows():
    A = [old(0, 47, 460, 267)] + [cell(f'look{l}', 46, 44, sh(), M(l, STAND), at=(24, 38)) for l in (1, 2, 3)] + [black(f'black{l}', M(l, STAND), 46, 44, at=(24, 38)) for l in (1, 2)] + [cell('fists', 24, 44, *[(ink(block(FIST[l], (6, 7), a)), x, l * 13 - 13) for l in (1, 2, 3) for x, a in ((0, 90), (11, 0))], at=(0, 0))]
    P_ = [poke(1, 'jab', JAB, 32), poke(1, 'toe', TOE, 32), poke(2, 'heel', HEEL, -32), poke(2, 'shove', SHOVE, 33)]
    C = foe('crab', 0); T = cell('through2', 180, 60, sh(), M(2, LAID), *[q for i, (a, y, k) in enumerate(((36, 0, 1), (72, -7, 1), (108, 0, .5), (142, -7, 0))) for q in ((sh(9), a, y), (dent(C, k), a, y))], at=(24, 50))
    W = cell('wall2', 120, 60, (slab(), 82, -2), sh(), (sh(12), 46, 0), M(2, HIGH), (foe('bang', 0), 46, 0), at=(24, 50))
    return [A, [old(0, 357, 620, 747), wait(1, 30), wait(2, 32), wait(3, 36)], [old(0, 1675, 980, 2055), blow(2)], [blow(1), blow(3)], P_, [cell(f'draw{i + 1}', 60, 46, sh(), M(1 + i, p), at=(30, 40)) for i, p in enumerate(DRAW)] + [T], [W]]
if __name__ == '__main__':
    R = rows(); w = [int(a) for a in sys.argv[1:]]; sheet([R[i] for i in w] if w else R, 'part' if w else 'step2', 5 if not w else 3)
