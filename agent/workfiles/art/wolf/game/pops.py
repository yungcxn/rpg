# pops.py <file> [level]: what jumps from one frame of a move to the next (a loop's last to its first too), read from game.py's export: the px that change
# beside the move's own middle value, how far head and hands go; the worst first. a blow may jump, a gait or a rest may not
import collections, os, sys
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None                        # the sheets are our own
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/wolf/game'); LOOPS = ('idle', 'walk', 'run', 'tired'); C = 208 if sys.argv[1:2] in (['bone'], ['swap'], ['morph']) else 128      # the bone's cells are wider (CELLS)
def rows(name, l):
    im = np.array(Image.open(f'{G}/{name}_{l}.png')); R = collections.OrderedDict()
    for t in open(f'{G}/{name}_{l}.txt'): w = t.split(); R.setdefault((w[0], w[1]), []).append({k: tuple(map(int, v.split(','))) for k, v in zip(w[5::2], w[6::2]) if ',' in v})
    return [(k, [im[r * C:(r + 1) * C, i * C:(i + 1) * C] for i in range(len(m))], m) for r, (k, m) in enumerate(R.items())]
if __name__ == '__main__':
    out = []
    for l in map(int, sys.argv[2:3] or '123'):
        for (n, f), px, m in rows(sys.argv[1], l):
            pairs = [(i, i + 1) for i in range(len(m) - 1)] + ([(len(m) - 1, 0)] if n in LOOPS and len(m) > 1 else [])
            if not pairs: continue
            ink = [(p[..., 3] > 0) for p in px]; d = [int((ink[a] ^ ink[b]).sum()) for a, b in pairs]; mid = sorted(d)[len(d) // 2] or 1
            for (a, b), v in zip(pairs, d):
                far = {h: max(abs(m[a][h][0] - m[b][h][0]), abs(m[a][h][1] - m[b][h][1])) for h in m[a]}; out.append((v / max(mid, 40), f'{n} {f} level {l}: {a} -> {b}, {v} px of outline (middle {mid}), head {far["mouth"]}, hands {far["rh"]} {far["lh"]}', n in LOOPS, far['mouth']))
    print('gaits and rests:'); [print(' ', t) for t in [t for k, t, loop, h in sorted(out, reverse=True) if loop and (k > 1.7 or h > 4)][:12]]
    print('the rest, the ten worst:'); [print(' ', t) for t in [t for k, t, loop, h in sorted(out, reverse=True) if not loop][:10]]
