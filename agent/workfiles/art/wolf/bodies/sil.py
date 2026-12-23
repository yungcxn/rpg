# sil.py <out> [sets]: levels 1 2 3 down, 1 2 3 right, flat black; today's wolf in the first row
import sys, numpy as np
from multiprocessing import Pool
from PIL import Image
sys.path.insert(0, '..')
import glyph, sdf, model
def one(k):
    s, f, l, i = k; B, y, h = model.build(s, l, i, f); r = sdf.render(B, y, (0, 0), False); return k, r[1] >= 0
if __name__ == '__main__':
    sets = sys.argv[2] if len(sys.argv) > 2 else 'abcde'; K = 5; o = Image.new('RGB', (64 * 6, 48 * (1 + len(sets))), (170, 170, 170))
    for c, f in enumerate(('down', 'right')):
        for l in '123':
            for y, r in enumerate(glyph.load('wolf_ae', f'd_{f}_{l}')[0]):
                for x, q in enumerate(r):
                    if q != '.': o.putpixel(((c * 3 + int(l) - 1) * 64 + x, y), (0, 0, 0))
    with Pool(18) as p:
        for (s, f, l, i), m in p.imap(one, [(s, f, l, 0) for s in sets for f in ('down', 'right') for l in (1, 2, 3)]):
            ys, xs = np.nonzero(m); print(s, f, l, 'box+ink', xs.max() - xs.min() + 3, ys.max() - ys.min() + 3, 'x', xs.min(), xs.max(), 'rows', ys.min(), ys.max(), m.sum())
            dy = 46 - ys.max()
            for y, x in zip(ys, xs):
                if 0 <= y + dy: o.putpixel(((('down', 'right').index(f) * 3 + l - 1) * 64 + int(x), int(y + dy) + 48 * (1 + sets.index(s))), (0, 0, 0))
    o.resize((o.width * K, o.height * K), 0).save(sys.argv[1])
