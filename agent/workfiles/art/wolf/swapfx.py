"""swapfx.py: what a change of weapon leaves, out of the picked clip's own drawing (swap.py hole; claws.py gouges; voice.py breath), as clawfx.py's sheet:
swapfx_<level>.png, .txt; tight.py swapfx_1 swapfx_2 swapfx_3 after it. dent_<weapon>: the hole it came out of, it closes from its rim; furrow: he tries the
new claws; breath_off, breath_on: from his mouth on. flash_<weapon>: he is white for a moment, a picture each. claw<n>, wood<n>, rag<n>: what falls off him, out of game.py's sheet swap, round its own middle, a
picture a quarter turn; `mouth` in its lines is where it was on him
swapfx.py flash <body> <weapon>: only flash_<weapon>, on the body of another level, out of its sheet swap in mixed/c<body>, beside it"""
import os, sys
if sys.argv[1:2] == ['flash']: os.environ['GAME'] = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'agent/scratch/wolf/mixed', 'c' + sys.argv[2])
from game import *
import clawfx, claws, voice, swap
WHERE = dict(claw='loose_claws', wood='loose_tree', rag='loose_howl')
def worn(l):                                         # the loose pieces of the sheet swap: (row name, facing) -> their px, round the middle, and that
    im = Image.open(f'{GAME}/swap_{l}.png').convert('RGBA'); back = {v: k for k, v in RGB.items()}; keys = []; out = {}
    for w in map(str.split, open(f'{GAME}/swap_{l}.txt')):
        k = (w[0], w[1]); k in keys or keys.append(k)
        for n, of in WHERE.items():
            if w[0] != of: continue
            i, r = int(w[2]), keys.index(k); p = im.crop((i * 208, r * 208, i * 208 + 208, r * 208 + 208)).load()
            px = {(x - 104, y - 124): back[p[x, y][:3]] for x in range(208) for y in range(208) if p[x, y][3]}
            a, b = (round((min(q[j] for q in px) + max(q[j] for q in px)) / 2) for j in (0, 1)); out[f'{n}{i}', w[1]] = {(x - a, y - b): c for (x, y), c in px.items()}, (a, b)
    return out
FLASH = dict(claws=(8, 14, 20), jaw=(18,), howl=(26,))  # the ticks of on_<weapon> he is white from, with what he wears (Change.zig's own); a sheet's frames may be cut otherwise
def frame_at(l, move, f, tick):
    at = 0
    for w in map(str.split, open(f'{GAME}/swap_{l}.txt')):
        if (w[0], w[1]) != (move, f): continue
        if at == tick: return int(w[2])
        at += int(w[4])
    raise SystemExit(f'swap_{l} {move} {f}: no frame begins at tick {tick}')
def white(l):
    I = [Image.open(p).convert('RGBA') for p in (f'{GAME}/swap_{l}.png', f'{GAME}/swap_{l}_jaw0.png')]; keys = []; out = {}
    for w in map(str.split, open(f'{GAME}/swap_{l}.txt')): (w[0], w[1]) in keys or keys.append((w[0], w[1]))
    for n, at in FLASH.items():
        for f in ('right', 'down', 'up'):
            out[f'flash_{n}', f] = []; r = keys.index((f'on_{n}', f))
            for i in (frame_at(l, f'on_{n}', f, t) for t in at):
                px = {}
                for im in I:
                    if im.width <= i * 208: continue
                    p = im.crop((i * 208, r * 208, i * 208 + 208, r * 208 + 208)).load(); px |= {(x - 104, y - 124): 'k' if p[x, y][:3] == RGB['k'] else 'W' for x in range(208) for y in range(208) if p[x, y][3]}
                out[f'flash_{n}', f].append((px, 2))
    return out
def quarter(px, n): return px if n == 0 else quarter({(-y, x): c for (x, y), c in px.items()}, n - 1)
def hole(l, r, life):                                # still open for nearly half its time, then each picture of the clip
    c, shot = clawfx.tape(); random.seed(20 + r); swap.hole(c, 0, 0, r, life); half = round(life * .45); return [(shot(0), half * 2)] + [(shot(t), 4) for t in range(half, life, 2)]
def breath(l, size, f):
    c, shot = clawfx.tape(); random.seed(30); n = 14 + 2 * l; voice.breath(c, 0, 0, 0, f == 'right', l, size, n); P = [shot(t) for t in range(n)]
    return [({(x, -y): v for (x, y), v in px.items()} if f == 'up' else px, 2) for px in P if px]
def rows(l):
    for n, r, life in (('jaw', 6 + l, 34), ('bone', 7 + l, 40), ('tree', 9 + 2 * l, 40)): yield f'dent_{n}', 'right', hole(l, r, life)
    px = {(a, b): c for (a, b), c in claws.gouges(12, l, 9).items()}; fade = lambda p: [(p, 28)] + [(claws.eroded(p, (k + 1) / 9, 9), 4) for k in range(8)]
    yield 'furrow', 'right', fade(px); yield 'furrow', 'down', fade({(b, round(a * .75)): c for (a, b), c in px.items()}); yield 'furrow', 'up', fade({(b, -round(a * .75)): c for (a, b), c in px.items()})
    for n, size in (('off', 1.2), ('on', 1.7)):
        for f in ('right', 'down', 'up'): yield f'breath_{n}', f, breath(l, size, f)
    for (n, f), P in white(l).items(): yield n, f, P
    for (n, f), (px, _) in sorted(worn(l).items()): yield n, f, [(quarter(px, k), 4) for k in range(4)]
if __name__ == '__main__' and sys.argv[1:2] == ['flash']: clawfx.sheet(int(sys.argv[3]), lambda l: ((n, f, P) for (n, f), P in white(l).items()), 'swapfx')
elif __name__ == '__main__':
    for l in (1, 2, 3):
        clawfx.sheet(l, rows, 'swapfx'); at = {k: m for k, (_, m) in worn(l).items()}; p = f'{GAME}/swapfx_{l}.txt'; L = [s.split() for s in open(p)]
        open(p, 'w').write('\n'.join(' '.join(w + ([f'mouth', f'{104 + at[w[0], w[1]][0]},{124 + at[w[0], w[1]][1]}'] if (w[0], w[1]) in at else [])) for w in L) + '\n')
