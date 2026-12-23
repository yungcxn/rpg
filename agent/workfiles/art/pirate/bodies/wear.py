# build.py [sets]: j's own frames (pirate_fj/raw) with a head out of heads.py on them -> strips; prints the checks of bodies7/pirate.txt
# a head is a list of pieces (x, y, rows[, late]): '.' leaves j's px, '_' clears it; it moves with j's head, late pieces a frame later
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); sys.path.insert(0, D + '/..')
import glyph, heads
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); HEAD = [0, 0, 0, 1, 1, 1, 0, 0]; LATE = [0, 0, 0, 0, 1, 1, 1, 0]
def wear(base, pieces):
    out, masks = [], []
    for i, g in enumerate(base):
        r = [list(q) for q in g]; own = set()
        for x0, y0, rows, *late in pieces:
            for y, q in enumerate(rows.split()):
                for x, c in enumerate(q):
                    if c == '.': continue
                    X, Y = x0 + x, y0 + y + (LATE if late else HEAD)[i]; r[Y][X] = '.' if c == '_' else c; own.add((X, Y))
        for x, y in list(own):
            if r[y][x] not in '.k':
                for a, b in N4:
                    if r[y + b][x + a] == '.': r[y + b][x + a] = 'k'; own.add((x + a, y + b))
        for y in range(1, 47):
            for x in range(1, 63):
                if r[y][x] == '.' != g[y][x] or r[y][x] == '.' and g[y][x] == '.':
                    if all(r[y + b][x + a] != '.' for a, b in N4): r[y][x] = 'k'; own.add((x, y))
        out.append([''.join(q) for q in r]); masks.append(own)
    return out, masks
def main():
    for s in (sys.argv[1] if len(sys.argv) > 1 else 'abcdefgh'):
        for f in ('down', 'right'):
            for l in '123':
                k = f'{s}{l}{f[0]}'
                if k not in heads.H: continue
                j = glyph.load('pirate_fj', f'j_{f}_{l}'); c, m = wear(j, heads.H[k]); glyph.save(c, 'r7_pirate', f'{s}_{f}_{l}')
                off = sum(c[i][y][x] != j[i][y][x] for i in range(8) for y in range(48) for x in range(64) if (x, y) not in m[i])
                brow = 33 if f == 'down' else 32; cols = range(29, 35) if f == 'down' else range(33, 37)
                skin = []
                for x in cols:
                    n = 0; y = brow - 1
                    while c[0][y][x] in 'ou': n += 1; y -= 1
                    skin.append(n)
                hat = [(x, y) for x, y in m[0] if y < brow]; w = max(x for x, y in hat) - min(x for x, y in hat) + 1; h = 13 if f == 'down' else 14
                low = [(x, y) for x, y in m[0] if y > 36]
                print(k, 'off j', off, '| skin rows to brow', max(skin), '| crown over hair', 24 - min(y for x, y in hat), f'| width {w} on {h}: {w - h:+}', f'| px on chest and coat {len(low)}', 'FAULT' if off or max(skin) > 1 or min(y for x, y in hat) < 20 or w - h > 6 else '')
if __name__ == '__main__': main()
