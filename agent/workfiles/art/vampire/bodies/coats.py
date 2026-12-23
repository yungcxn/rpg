# coats.py: the Count and the Duelist (r5_vampire_fj f h) to the px, other coats and their night. page letters: count a to f, duelist g to l
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
DUSK = {'W': 'p', 'n': 'p', 'y': 'n'}  # palette.zig dusk: what the game blends in as the night comes
def coat(g):
    """px of cloth: navy and blue, and the ink folds inside; the shade of hair and face is left out: its blue touches sky or snow"""
    c = {(x, y) for y in range(48) for x in range(64) if g[y][x] in 'nb'}
    at = lambda x, y: g[y][x] if 0 <= x < 64 and 0 <= y < 48 else '.'
    head = {(x, y) for x, y in c if y < 34 and sum(at(x + a, y + b) in 'yW' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) >= 2}
    c -= head
    fold = {(x, y) for y in range(34, 46) for x in range(1, 63) if g[y][x] == 'k' and (x - 1, y) in c and (x + 1, y) in c}
    return c, fold
def make(src, lit, body, fold_to, lining, extra):
    out = []
    for g in src:
        c, fold = coat(g); r = [list(q) for q in g]
        for y in range(48):
            for x in range(64):
                q = r[y][x]
                if (x, y) in c: r[y][x] = lit if q == 'b' else body
                elif (x, y) in fold: r[y][x] = fold_to
                elif q in lining and not (y < 32 and q == 'r' and g[y][x - 1] in 'Wy' and g[y][x + 1] in 'iWyw'): r[y][x] = lining[q]
        out.append([''.join(q) for q in r])
    return [[''.join(extra.get(q, q) for q in r) for r in g] for g in out]
SETS = [('as shown', lambda s: s), ('its night', lambda s: [[''.join(DUSK.get(c, c) for c in r) for r in g] for g in s]),
        ('black red', lambda s: make(s, 'w', 'k', 'w', {}, {})),
        ('black red night', lambda s: make(s, 'w', 'k', 'w', {}, DUSK)),
        ('red outside', lambda s: make(s, 'r', 'w', 'k', {'r': 'k', 'w': 'k'}, {})),
        ('black violet', lambda s: make(s, 'p', 'k', 'p', {}, {}))]
if __name__ == '__main__':
    for base, letters in (('f', 'abcdef'), ('h', 'ghijkl')):
        for s, (_, fn) in zip(letters, SETS):
            for f in ('down', 'right'):
                for l in '123': glyph.save(fn(glyph.load('r5_vampire_fj', f'{base}_{f}_{l}')), 'r6_vampire', f'{s}_{f}_{l}')
    from PIL import Image  # the night panes: the grass goes dark, he does not
    for s in 'bdfhjl':
        for f in ('down', 'right'):
            for l in '123':
                p = f'{glyph.D}/r6_vampire/{{}}{s}_{f}_{l}.png'; im = Image.open(p.format('')).convert('RGB'); raw = Image.open(p.format('raw/')).convert('RGBA')
                dark = im.point([int(v * k) for k in (0.3, 0.42, 0.75) for v in range(256)]); dark.paste(raw, (0, 0), raw); dark.save(p.format(''))
