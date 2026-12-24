# pops.py <hat> [level] [from:to ..]: what the eye catches and no picture shows by itself, read from the exported marks and pngs:
# a held thing that jumps (hand px, angle) from a frame to the next, a head that jumps (top of the hat), a thing held where no fist is seen.
# from:to: moves that follow each other in play; idle to every move and back are always looked at. Facing right is the measure: a down or up
# value far over the right one's is a fault, but for the frame of a hit
import os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')]
from game import *
def marks(hat, level):
    out_ = {}
    for l in open(f'{GAME}/{hat}_{level}_marks.txt'):
        w = l.split(); k = 5; hs = []
        for _ in (0, 1):
            at = None if w[k + 1] == '-' else tuple(int(v) for v in w[k + 1].split(',')); ang = None if w[k + 2] == '-' else int(w[k + 2]); k += 3; behind = k < len(w) and w[k] == 'behind'; k += behind; long = 100
            if k < len(w) and w[k] == 'long': long = int(w[k + 1]); k += 2
            hs.append((at, ang, behind, long))
        out_.setdefault((w[0], w[1]), []).append((int(w[4]), hs, 'hit' in w))
    return out_
def rows(hat, level, M):
    im = Image.open(f'{GAME}/{hat}_{level}.png').convert('RGBA'); moves = list(dict.fromkeys(m for m, _ in M)); return im, {(m, f): (i * 3 + j) for i, m in enumerate(moves) for j, f in enumerate(FACINGS)}
def turn(a, b): return 0 if a is None or b is None else abs((a - b + 180) % 360 - 180)
def tip(h): return None if h[0] is None or h[1] is None else (h[0][0] + math.cos(math.radians(h[1])) * 26 * h[3] / 100, h[0][1] + math.sin(math.radians(h[1])) * 26 * h[3] / 100)
def far(a, b): return 0 if a is None or b is None else math.hypot(a[0] - b[0], a[1] - b[1])
def main(hat, level, pairs):
    M = marks(hat, level); im, row = rows(hat, level, M); px = im.load(); skin = {RGB[c] + (255,) for c in 'ou'}
    def top(m, f, i): return min((y for y in range(CELL) for x in range(20, 44) if px[i * CELL + x, row[m, f] * CELL + y][3]), default=0)
    def fist(m, f, i, h): x0, y0 = h[0]; return sum(px[i * CELL + x, row[m, f] * CELL + y] in skin for x in range(max(0, x0 - 3), min(CELL, x0 + 4)) for y in range(max(0, y0 - 3), min(CELL, y0 + 4)))
    names = list(dict.fromkeys(m for m, _ in M)); steps = [(n, i, n, i + 1) for n in names for i in range(max(len(M.get((n, f), ())) for f in FACINGS) - 1)]
    joins = [p for n in names[1:] for p in (('idle', n), (n, 'idle'))] + pairs
    print('move frame > frame: tip of the thing px, head px, a facing (down up right); a thing without a fist: f where its facing shows none')
    for a, i, b, j in steps + [(a, None, b, 0) for a, b in joins]:
        got = {}
        for f in FACINGS:
            A, B = M.get((a, f), ()), M.get((b, f), ()); k = len(A) - 1 if i is None else i
            if not A or k >= len(A) or j >= len(B): continue
            t, hs, _ = A[k]; _, hs2, hit = B[j]; got[f] = (max(far(tip(p), tip(q)) for p, q in zip(hs, hs2)), abs(top(a, f, k) - top(b, f, j)), hit)
        r = got.get('right', (0, 0, False)); bad = [f for f, (d, h, hit) in got.items() if f != 'right' and not hit and (d > max(24, r[0] + 12) or h > max(4, r[1] + 3))]
        if bad: print(f'{a} {"end" if i is None else i} > {b} {j}:', '  '.join(f'{f} {got[f][0]:.0f} {got[f][1]}' for f in got))
    for n in names:
        say = []
        for f in FACINGS:
            no = [i for i, (_, hs, _) in enumerate(M.get((n, f), ())) if any(h[0] and h[1] is not None and fist(n, f, i, h) < 2 for h in hs)]
            if no: say.append(f'{f} {len(no)} of {len(M[n, f])}: {",".join(map(str, no))}')
        if say: print(n, 'no fist |', ' | '.join(say))
if __name__ == '__main__':
    a = sys.argv[1:]; lv = [int(v) for v in a[1:] if v.isdigit()] or [2]; [main(a[0], l, [tuple(p.split(':')) for p in a[1:] if ':' in p]) for l in lv]
