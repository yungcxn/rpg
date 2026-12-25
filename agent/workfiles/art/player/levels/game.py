# game.py [out folder]: his bodies as the game takes them: level_<n>.png a level (1 is today's man with the ball roll toward us and away), a row a clip, its four sides after
# each other (down, up, right, left), a 48 x 32 px cell a frame, his ground point at 24, 30; bodies.txt a line a cell in the same order:
# <clip> <side> <frame> cell <column>,<row> sheet <tx>,<ty> [hand|off <levels> <dx>,<dy>]..: the sheet's tile of level 1's frame, by which the game asks for it,
# and how far a hand and its blade move out from level 3 on (drawn/holds.txt). A sheet tile that two clips share is written once.
import os, sys
from concurrent.futures import ProcessPoolExecutor
import opencoat as oc
from him import RGB, Image
from his_arms import HOLD
from his_clips import CLIPS, D4, BOW_LEVELS, BOW_ROWS, ROOT
W, H, X0, Y0 = 48, 32, 24, 30; LEVELS = (1, 2, 3, 4, 5)
def rows():                                             # [(name, clip, gain)] in the pictures' order
    return [(c + (f'_{g + 1}' if g else ''), c, g) for c in CLIPS for g in range(BOW_LEVELS if c.startswith('bow_') else 1)]
def frames():                                           # every cell once: name, clip, side, frame, gain, column, row, tile
    seen = set(); out = []; r = 0
    for name, clip, gain in rows():
        col = 0; first = len(out)
        for d in D4:
            tx, ty, n, w, flip = CLIPS[clip][d]
            if flip: continue                           # the game mirrors the other side's frame
            for i in range(n):
                t = tx + i * w, ty + BOW_ROWS * gain
                if t in seen: continue
                seen.add(t); out.append((name, clip, d, i, gain, col, r, t)); col += 1
        r += len(out) > first
    return out
def body(clip, d, i, level, gain):
    if clip == 'roll' and level == 1 and d in ('down', 'up'): return oc.rolled(d, i, 1)
    return oc.wear(clip, d, i, level, gain)
def picture(level):
    F = frames(); im = Image.new('RGBA', ((max(f[5] for f in F) + 1) * W, (max(f[6] for f in F) + 1) * H)); p = im.load(); bad = []
    for name, clip, d, i, gain, col, r, _ in F:
        q = body(clip, d, i, level, gain)
        if not q: bad.append(f'{name} {d} {i} level {level}: empty')
        for (x, y), c in q.items():
            if 0 <= x + X0 < W and 0 <= y + Y0 < H: p[col * W + x + X0, r * H + y + Y0] = RGB[c] + (255,)
            else: bad.append(f'{name} {d} {i} level {level}: px {x},{y} past his cell')
    return im, bad
def marks():
    out = []
    for name, clip, d, i, gain, col, r, t in frames():
        side = 'right' if d == 'left' else d; s = ''
        for off, word in ((False, 'hand'), (True, 'off')):
            for lv, l in (('3', 3), ('45', 4)):
                m = HOLD.get((clip, side, i, off, l))
                if m and m != (0, 0): s += f' {word} {lv} {-m[0] if d == "left" else m[0]},{m[1]}'
        out.append(f'{name} {d} {i} cell {col},{r} sheet {t[0]},{t[1]}{s}')
    return out
if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else f'{ROOT}/agent/scratch/player/game'; os.makedirs(out, exist_ok=True)
    with ProcessPoolExecutor(5) as ex: done = list(ex.map(picture, LEVELS))
    bad = [b for _, q in done for b in q]
    for l, (im, _) in zip(LEVELS, done): im.save(f'{out}/level_{l}.png', optimize=True)
    text = marks(); open(f'{out}/bodies.txt', 'w').write('\n'.join(text) + '\n')
    print(len(text), 'frames a level', done[0][0].size, len(bad), 'faults', *bad[:20], sep='\n' if bad else ' '); sys.exit(bool(bad))
