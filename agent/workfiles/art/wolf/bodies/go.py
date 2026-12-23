# go.py [sets=abcde] [frames=0|all]: renders the strips (all: 8 frames, saved by glyph) ; frames 0 only draws the look sheet
# t/look_<sets>.png : a row a set and frame, down 1 2 3 right 1 2 3, on grass
import sys, os, numpy as np
from multiprocessing import Pool
sys.path.insert(0, '..')
import glyph, sdf, model, coat
ME = 'r7_wolf'; NAME = dict(b='a', c='b', d='c', e='d')   # the knuckle walker (a in model.py) was left out: left_out/; F = ('down', 'right')
F = ('down', 'right')
def one(k):
    s, f, l, i = k; B, y, h = model.build(s, l, i, f)
    r = sdf.render(B, y, model.SHIFT.get((s, f), (0, 0))); g = coat.claws(sdf.paint(B, r, coat.colour(s, l, i, f, h)), B, y, r[3], l, f, s)
    return k, coat.finish(g, s, l, i, f, h)
def run(sets, frames):
    with Pool(18) as p: return dict(p.map(one, [(s, f, l, i) for s in sets for f in F for l in (1, 2, 3) for i in frames], 1))
if __name__ == '__main__':
    from PIL import Image
    sets = sys.argv[1] if len(sys.argv) > 1 else 'bcde'; al = sys.argv[2] if len(sys.argv) > 2 else '0'; K = int(sys.argv[3]) if len(sys.argv) > 3 else 5
    fr = range(8) if al == 'all' else [int(q) for q in al.split(',')]; R = run(sets, fr); shown = (0, 4) if al == 'all' else fr
    if al == 'all':
        for s in sets:
            for f in F:
                for l in (1, 2, 3): glyph.save([R[s, f, l, i] for i in range(8)], ME if s in NAME else ME + '/left_out', f'{NAME.get(s, s)}_{f}_{l}')
    grass = Image.open('../grass.png').convert('RGB'); o = Image.new('RGB', (384, 48 * len(sets) * len(shown)))
    for r, (s, i) in enumerate((s, i) for s in sets for i in shown):
        for c, (f, l) in enumerate((f, l) for f in F for l in (1, 2, 3)):
            o.paste(grass, (c * 64, r * 48))
            for y, q in enumerate(R[s, f, l, i]):
                for x, ch in enumerate(q):
                    if ch != '.': o.putpixel((c * 64 + x, r * 48 + y), glyph.RGB[ch])
    o.resize((384 * K, o.height * K), 0).save(f't/look_{sets}.png')
