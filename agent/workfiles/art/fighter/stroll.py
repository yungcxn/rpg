# stroll.py: the strips of the body page out of walker.py, on grass that runs under his feet by his own step (nothing slides). all loops close.
# python3 stroll.py -> scratch/fighter/round3/*.png, rows of C frames
import os, sys; from concurrent.futures import ProcessPoolExecutor
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import man as kit; from walker import figure
stage = kit.stage; INV = {c: r[:3] for r, c in stage.BACK.items()}; OUT = f'{kit.ROOT}/agent/scratch/fighter/round3'; PICKS = f'{kit.ROOT}/agent/workfiles/art/picks'; C = 32; TILE = stage.Scene(w=256, h=256, seed=9).ground
def floor(w, h, sx=0, sy=0): o = Image.new('RGB', (w, h)); [o.paste(TILE, (x, y)) for x in range(-round(sx) % 256 - 256, w, 256) for y in range(-round(sy) % 256 - 256, h, 256)]; return o
def put(im, px, x, y, shade=True):
    p = im.load(); W, H = im.size
    if shade:
        for a in range(-8, 9):
            for b in range(-1, 4):
                if (a / 8) ** 2 + ((b - 1) / 2.3) ** 2 <= 1 and 0 <= x + a < W and 0 <= y + b < H: p[x + a, y + b] = INV['g']
    for (a, b), c in px.items():
        if 0 <= x + a < W and 0 <= y + b < H: p[x + a, y + b] = INV[c]
def save(name, fr):
    w, h = fr[0].size; o = Image.new('RGB', (min(C, len(fr)) * w, -(-len(fr) // C) * h)); [o.paste(f, (i % C * w, i // C * h)) for i, f in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{OUT}/{name}.png'); return f'{name} {w} {h} {len(fr)}'
def flip(px): return {(-x, y): c for (x, y), c in px.items()}
def trio(job):                                       # levels 1 2 3 side by side, one move, one side. walk: 16 px a loop of 18, run: 32 px a loop of 12
    st, view, move = job; n, each, way = dict(idle=(32, 4, 0), walk=(18, 3, 16), run=(12, 2, 32))[move]; loops = 1 if move == 'idle' else 16 * (1 if move == 'walk' else 1) if False else 1; N = n * (256 // way) if way else n; fr = []
    for i in range(min(N, 288 if move == 'walk' else 96)):
        s = way * i / n; im = floor(116, 44, *((s, 0) if view == 'right' else (0, s if view == 'down' else -s))); [put(im, figure(st, l, view, move, i // each), 20 + 38 * (l - 1), 36) for l in (1, 2, 3)]; fr.append(im)
    return save(f'{st}_{view}_{move}', fr)
def field(job):                                      # as in the game: he stands, walks a square, runs home; the player goes ahead of him
    st, lv = job; W, H = 176, 100; G = floor(W, H); fr = []; x, y = 34.0, 40.0; way = [('idle', 'down', 24), ('walk', 'right', 62), ('walk', 'down', 42), ('walk', 'left', 62), ('walk', 'up', 42), ('idle', 'right', 16), ('run', 'right', 40), ('run', 'down', 16), ('run', 'left', 40), ('run', 'up', 16), ('idle', 'down', 24)]
    for move, d, n in way:
        for i in range(n):
            v = dict(idle=0, walk=16 / 18, run=32 / 12)[move]; x += v * ((d == 'right') - (d == 'left')); y += v * ((d == 'down') - (d == 'up')); px = figure(st, lv, 'right' if d == 'left' else d, move, i // dict(idle=4, walk=3, run=2)[move]); im = G.copy(); put(im, flip(px) if d == 'left' else px, round(x), round(y)); fr.append(im)
    return save(f'field_{st}_{lv}', fr)
def picked(name, i): im = Image.open(f'{PICKS}/{name}.png').convert('RGBA').crop((i * 64, 0, i * 64 + 64, 48)); p = im.load(); return {(x - 32, y - 46): stage.BACK[p[x, y][:3]] for x in range(64) for y in range(48) if p[x, y][3]}
def line(view):                                      # beside the others: player, cyborg, pirate, then the four sets at level 3 (and the old big one last)
    fr = []
    for i in range(32):
        im = floor(272, 48); put(im, stage.player('idle', view, i // 8 % 2).px, 18, 40); put(im, picked(f'cyborg-body-{view}-2', i // 4), 46, 40); put(im, picked(f'pirate-body-tricorn-{view}-2', i // 4), 80, 40); [put(im, figure(s, 2, view, 'idle', i // 4), 116 + 32 * k, 40) for k, s in enumerate('abcd')]; put(im, picked(f'fighter-body-{view}-2', i // 4), 248, 40); fr.append(im)
    return save(f'line_{view}', fr)
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(6) as ex: a = ex.map(trio, [(s, v, m) for s in 'abcd' for v in ('down', 'right', 'up') for m in ('idle', 'walk', 'run')]); b = ex.map(field, [(s, l) for s in 'abcd' for l in (1, 2, 3)]); c = ex.map(line, ('right', 'down')); print('\n'.join([*a, *b, *c]))
