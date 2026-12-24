# drawn.py <set>.. | sheet <file> <set>..: levels drawn by hand as letter grids over today's man (drawn/<set>.txt), five levels in four sides.
# a block: "<front|right|back|left> <level> <top row> [on <level>]", then rows of 24 letters, x -12 to 11. "." what lies under shows, "_" cuts it away.
# "swap ur rw": his left side is the right one mirrored with these letters changed in all he wears. on <level>: drawn over that level of the same side instead of the bare man. no left block: the right one mirrored. ink is closed round it all.
import sys
from him import *
SIDES = dict(front='down', right='right', back='up', left='left'); D = f'{HOME}/drawn'
BEHIND = {'1': 'u', '2': 'w', '3': 'r', '4': 'k', '5': 'e'}     # digits: seen only where nothing stands before them
def blocks(name):
    B = {}; at = None
    for ln in open(f'{D}/{name}.txt').read().split('\n'):
        w = ln.split()
        if w and w[0] == 'swap': B['swap'] = dict(w[1:])
        elif w and w[0] in SIDES: at = (w[0], int(w[1])); B[at] = (int(w[2]), int(w[4]) if len(w) > 4 else 1, [])
        elif at and ln.strip() and not ln.startswith('#'):
            if len(ln) != 24: print(f'{name} {at} row {B[at][0] + len(B[at][2])}: {len(ln)} letters')
            B[at][2].append(ln)
    return B
def worn(B, side, level):                            # every px a level draws itself, its base levels too
    if level == 1: return set()
    if (side, level) not in B: return worn(B, side, level - 1)
    top, on, rows = B[side, level]; return worn(B, side, on) | {(x - 12, top + r) for r, ln in enumerate(rows) for x, c in enumerate(ln) if c not in '._'}
def px(B, side, level, i=0):
    if level == 1: return dict(frame('idle', SIDES[side], i).px)
    if (side, level) not in B:
        if side == 'left' and ('right', level) in B: w, T = B.get('swap', {}), worn(B, 'right', level); return {(-1 - x, y): w.get(c, c) if (x, y) in T else c for (x, y), c in px(B, 'right', level, i).items()}
        return px(B, side, level - 1, i)
    top, on, rows = B[side, level]; q = px(B, side, on, i)
    for r, ln in enumerate(rows):
        for x, c in enumerate(ln):
            if c == '_': q.pop((x - 12, top + r), None)
            elif c in BEHIND: q.setdefault((x - 12, top + r), BEHIND[c])
            elif c != '.': q[x - 12, top + r] = c
    for (x, y), c in list(q.items()):
        if c != 'k':
            for a in ((1, 0), (-1, 0), (0, 1), (0, -1)): q.setdefault((x + a[0], y + a[1]), 'k')
    return q
def breath(q, i):                                     # the second idle frame of a dressed man: shoulders sink a px, head and hem stay
    if not i: return q
    mid = {-9: -10, -8: -9, -7: -8, -6: -7}; return {**{(x, y): c for (x, y), c in q.items() if y not in mid}, **{(x, y): q[x, m] for y, m in mid.items() for x in range(-12, 12) if (x, m) in q}}
def table(name, i=0):
    B = blocks(name); o = Image.new('RGB', (160, 128), RGB['l']); p = o.load()
    for r, s in enumerate(SIDES):
        for l in (1, 2, 3, 4, 5):
            for a in range(-6, 7): p[l * 32 - 16 + a, r * 32 + 28] = RGB['g']
            for (x, y), c in (px(B, s, 1, i) if l == 1 else breath(px(B, s, l), i)).items(): p[l * 32 - 16 + x, r * 32 + 28 + y] = RGB[c]
    return o
def check(name):
    B = blocks(name)
    for s in SIDES:
        A = [px(B, s, l) for l in (1, 2, 3, 4, 5)]; F = A[0]; ch = [sum(p.get(k) != q.get(k) for k in set(p) | set(q)) / len(set(p) | set(q)) for p, q in zip(A, A[1:])]; ol = [len(set(p) & set(q)) / len(set(p) | set(q)) for p, q in zip(A, A[1:])]
        eyes = [l + 1 for l, q in enumerate(A) if any(q.get(k) != 'W' for k, c in F.items() if c == 'W')]
        print(name, s.ljust(5), 'changed', *['%.2f' % v for v in ch], ' outline', *['%.2f' % v for v in ol], ' size', *['%dx%d' % (max(x for x, _ in q) - min(x for x, _ in q) + 1, max(y for _, y in q) - min(y for _, y in q) + 1) for q in A], ' eyes covered' if eyes else '', eyes or '')
if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'strip':                              # strip <dir> <set>..: the page's strips, two idle frames of 160x128
        for n in a[2:]: o = Image.new('RGB', (320, 128)); [o.paste(table(n, i), (160 * i, 0)) for i in (0, 1)]; o.save(f'{a[1]}/{n}.png')
    elif a[0] == 'last':                             # last <file> <set>..: every set's level 5 beside today's man, two frames
        W = 32 * len(a[2:]) + 32; o = Image.new('RGB', (2 * W, 128))
        for i in (0, 1):
            T = [table(n, i) for n in a[2:]]; o.paste(T[0].crop((0, 0, 32, 128)), (W * i, 0)); [o.paste(t.crop((128, 0, 160, 128)), (W * i + 32 + 32 * j, 0)) for j, t in enumerate(T)]
        o.save(a[1])
    elif a[0] == 'sheet':
        k = 4; T = [table(n) for n in a[2:]]; o = Image.new('RGB', (2 * (160 * k + 8), -(-len(T) // 2) * (128 * k + 8)), (20, 20, 20)); [o.paste(t.resize((160 * k, 128 * k), 0), (j % 2 * (160 * k + 8), j // 2 * (128 * k + 8))) for j, t in enumerate(T)]; o.save(a[1])
    else:
        for n in a:
            check(n); t = table(n); o = Image.new('RGB', (128 * 9, 96 * 9 + 132), RGB['l']); o.paste(t.crop((32, 0, 160, 96)).resize((128 * 9, 96 * 9), 0), (0, 0)); o.paste(t, (0, 96 * 9 + 4)); o.save(f'{HOME}/../../../../scratch/player/r3/{n}.png')
