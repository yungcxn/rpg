"""the air_water set: what moves on and over the water, and the sand and mist beside it.
python3 air_water.py     draws the pieces, writes air_water.txt .png _height.png, reads them back

all of it lies flat: it has no height. a piece is drawn on a grid of the glyphs in land.GLYPH"""
import math
import random
import re

import numpy as np
from PIL import Image

from land import GLYPH, HERE, PAL

T, WIDE = 16, 32
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
# the lines the wind runs, a frame each: (row, from, to). they grow, lie long, break up; they run
# left, so the head is left
SAND = ([(8, 12, 20)], [(8, 6, 20), (9, 13, 24)], [(7, 20, 27), (8, 2, 19), (9, 10, 24)],
        [(7, 22, 29), (8, 1, 8), (8, 11, 19), (9, 15, 21)], [(8, 2, 6), (8, 13, 17), (9, 20, 23)])
LOW = ([(9, 14, 22)], [(9, 9, 24), (7, 4, 10)], [(9, 11, 29), (7, 1, 13), (6, 17, 23)],
       [(9, 17, 29), (9, 6, 12), (7, 1, 9)], [(9, 19, 25), (7, 3, 7)])
PAWS = (.4, .45), (.75, .75), (1, .95), (1, .62), (.92, .3)     # how wide, how full
BUNGS = 5, 8, 11, None                                  # the row the barrel's bung is at
SWIMS = (-3.2, 0), (-2.6, 1), (-2, 2)                   # how askew, how far turned
MISTS = (1, 58, 12), (4, 46, 10)                        # seed, tall, wide
MIST_FRAMES = 15
DARKER = {'o': 'u', 'u': 'w', 'w': 'k'}
TEXT = """\
air_water: what moves on and over the water, and beside it. made by air_water.py, never by hand.
read a line as in land.txt: name tx ty w h, then its words. a number at the end is the frame.
who shows them: src/game/view/world/place_air/

"""


def new(w, h):
    return [['.'] * (T * w) for _ in range(T * h)]


def drawn(w, h, x, y, rows):
    grid = new(w, h)
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            grid[y + j][x + i] = c
    return grid


def run(grid, y, x0, x1, c, gap=()):
    for x in range(x0, x1):
        if x not in gap:
            grid[y][x] = c


def sand_line(k):
    grid = new(2, 1)
    for y, a, b in SAND[k]:
        half = a + (b - a) * (3 if y == 8 else 1) // 5
        run(grid, y, a, half, 'W')
        run(grid, y, half, b, 's')
        if y == 8 and k in (1, 2, 3):
            run(grid, y + 1, a + 3, half + 2, 'o', range(a + 7, a + 9))
    return grid


def low_line(k):
    grid = new(2, 1)
    for y, a, b in LOW[k]:
        half = a + (b - a) * (2 if y == 9 else 3) // 5
        run(grid, y, a, half, 'W')
        run(grid, y, half, b, 's')
        if y == 9 and k in (1, 2, 3):
            run(grid, y + 1, a + 5, b - 2, 'o', range(a + 9, a + 12))
    return grid


def paw(wide, full):
    """a gust on the water from above: it roughens it, dark, in a torn patch, it never whitens it"""
    rng, grid = random.Random(11), new(4, 1)
    for y in (0, 2, 3, 5, 7, 8, 10, 12, 14):
        x = 1 + rng.randrange(6)
        while x < 62:
            n, keep = rng.choice((2, 3, 3, 4, 5, 7)), rng.random()
            step, gap = rng.random() < .3, rng.choice((2, 3, 4, 6, 8))
            u, v = (x + n / 2 - 30) / (31 * wide), (y - 7) / 8.5
            if u * u + v * v <= .98 and keep <= full * (1.08 - .45 * (u + 1) / 2):
                for i in range(min(n, 64 - x)):
                    grid[y + (step and i >= n - 1 and y < 15)][x + i] = 'n'
                if u < -.5 and keep < .2:
                    grid[y][x] = 'W'
            x += n + gap
    return grid


def barrel(k):
    """on its side; the staves turn, the bung comes round"""
    grid, top, low = new(2, 1), 3, 14
    for y in range(top, low + 1):
        half = 8 if 5 <= y <= 12 else 7 if y in (4, 13) else 6
        for x in range(10 - half, 10 + half):
            c = 'o' if y < 7 else 'u' if y < 12 else 'w'
            grid[y][x] = DARKER[c] if (y - top + k) % 4 == 0 else c
        for x in (5, 13):
            grid[y][x] = 'b' if y < 8 else 'n'
        grid[y][9 - half] = grid[y][10 + half] = 'k'
    for x in range(4, 15):
        grid[top - 1][x] = grid[low + 1][x] = 'k'
    if BUNGS[k]:
        grid[BUNGS[k]][9] = grid[BUNGS[k]][10] = 'k'
    return grid


def barrel_swims(k):
    """the same barrel afloat, empty, so it rides high and askew: one end dips, no bung in front"""
    (lean, turn), seed = SWIMS[k], 2 * k
    grid, line, top, low = new(2, 1), 13, 2, 14
    for x in range(1, 19):
        off = x - 9.5
        cut = round(3.2 * (abs(off) / 8.5) ** 2.6)
        for y in range(top + cut, low - cut + 1):
            v = (y - top) / (low - top)
            c = 'o' if v < .36 else 'u' if v < .74 else 'w'
            c = DARKER[c] if (y - top + turn) % 4 == 0 else c
            bend = .25 < v < .75
            if x + bend == 5 or x - bend == 14:
                c = 'b' if v < .45 else 'n'
            if y in (top + cut, low - cut) or x in (1, 18):
                c = 'k'
            to = y + round(lean * off / 8.5)
            if 0 <= to < line:
                grid[to][x] = c
    wet = [x for x in range(24) if grid[line - 1][x] != '.']
    for x in range(max(0, wet[0] - 1), wet[-1] + 2):
        if (x * 3 + seed) % 7 < 5:
            grid[line][x] = 'W' if (x + seed) % 4 else 'y'
    for x in range(wet[0] + 2, wet[-1] - 1):
        if (x + seed) % 5 < 3:
            grid[line + 1][x] = 'n'
    return grid


def plank(wet, dips=()):
    """a straight board; afloat the end that dips has the water over its lower half"""
    grid, deep = new(2, 1), 2 if wet else 3
    for x in range(3, 30):
        grid[7][x] = 'k'
        for d, c in enumerate('ouu'[:deep]):
            grid[8 + d][x] = c if (x * 7 + d * 3) % 11 else 'w'
        grid[8 + deep][x] = 'k' if not wet else 'W' if x % 6 < 4 else 'y'
        if x in (3, 29):
            run(grid, 8, x, x + 1, 'k')
            run(grid, 9, x, x + 1, 'k')
            run(grid, 7 + deep, x, x + 1, 'k')
        if x in (7, 25):
            grid[9][x] = 'k'
    for x in dips:
        grid[10][x] = '.'
        far = x < 9 or x > 23
        grid[9][x] = 'W' if x % (5 if far else 6) < (3 if far else 4) else 'y'
    return grid


def mist(which, k):
    """the damp off a fall: a torn sheet of fine drops, see through as his soft shadows are, never
    solid. rooted in the foam at 40 63 it climbs, leans out with the wind, thins from the top"""
    seed, tall, wide = MISTS[which]
    grid, u = new(3, 4), k / MIST_FRAMES
    up = 1 - (1 - min(1, (u + .05) / .42)) ** 2
    thin = 1 if u < .5 else max(0, 1 - (u - .5) / .5) ** .8
    lean = .25 + .75 * u
    for y in range(64):
        h = (63 - y) / tall
        if h > up:
            continue
        mid = 39 - 24 * lean * h ** 1.5 - 3 * math.sin(h * 6 - u * 7 + seed) * h ** .7
        half = (wide * (1 - .62 * h) * (1 - .35 * (1 - up))
                + 1.3 * math.sin(h * 9 + u * 5 + seed * 2))
        for x in range(48):
            v = (x - mid) / max(half, 1)
            if abs(v) > 1:
                continue
            fibre = (.8 + .34 * math.sin((x - mid) * 1.15 + seed + h * 3)
                     + .16 * math.sin((x - mid) * .5 - h * 6 + u * 4))
            dense = ((1 - v * v) ** .7 * (.74 * (1 - h) ** .9 + .24) * fibre * thin
                     * min(1, (up - h) * 5 + .25))
            if u > .5:
                dense -= .22 * (1 - thin) * h
            if dense * 16 > BAYER[y % 4][x % 4] + .6:
                coarse = BAYER[(y // 2) % 4][(x // 2 + y % 2) % 4]
                grid[y][x] = 'W' if dense > .12 and (.6 - h) * 22 > coarse + 1 else 'y'
    return grid


def pieces():
    out = {f'mist{which}{k:02d}': mist(which, k)
           for k in range(MIST_FRAMES) for which in range(len(MISTS))}
    out |= {f'run_sand{k}': sand_line(k) for k in range(len(SAND))}
    out |= {f'run_low{k}': low_line(k) for k in range(len(LOW))}
    out |= {f'paw{k}': paw(*of) for k, of in enumerate(PAWS)}
    out |= {f'barrel{k}': barrel(k) for k in range(len(BUNGS))}
    out |= {f'barrel_swims{k}': barrel_swims(k) for k in range(len(SWIMS))}
    out |= dict(plank_dry=plank(False), plank_a=plank(True), plank_b=plank(True, range(3, 14)),
                plank_c=plank(True, range(19, 30)))
    out['barrel_shade'] = drawn(2, 1, 2, 2, ['.' + 'i' * 18, 'i' * 20, '..' + 'i' * 16])
    out['plank_shade'] = drawn(2, 1, 1, 10, ['ii', 'i' * 28, '.' + 'i' * 26])
    out['dew0'] = drawn(1, 1, 6, 11, ['..y', 'l.l', '.ll'])
    out['dew1'] = drawn(1, 1, 6, 10, ['..W', '..W', 'l.l', '.ll'])
    return {n: np.array([[GLYPH[c] for c in row] for row in g], np.uint8) for n, g in out.items()}


def write(made):
    """in rows as they come: the page packs them anew"""
    lines, spots, x, y, deep = [], {}, 0, 0, 0
    for name, art in made.items():
        h, w = art.shape[0] // T, art.shape[1] // T
        if x + w > WIDE:
            x, y, deep = 0, y + deep, 0
        lines.append(f'{name} {x} {y} {w} {h}  flat')
        spots[name], x, deep = (x, y), x + w, max(deep, h)
    page = np.zeros(((y + deep) * T, WIDE * T), np.uint8)
    for name, (x, y) in spots.items():
        h, w = made[name].shape
        page[y * T:y * T + h, x * T:x * T + w] = made[name]
    image = Image.fromarray(page, 'P')
    image.putpalette(PAL.reshape(-1).tolist())
    image.save(HERE + 'air_water.png', transparency=0)
    flat = np.zeros((*page.shape, 4), np.uint8)
    Image.fromarray(flat, 'RGBA').save(HERE + 'air_water_height.png')
    open(HERE + 'air_water.txt', 'w').write(TEXT + '\n'.join(lines) + '\n')


def load():
    """name -> art from the files alone"""
    page = np.array(Image.open(HERE + 'air_water.png'))
    text = open(HERE + 'air_water.txt').read()
    spots = re.findall(r'\n(\w+) (\d+) (\d+) (\d+) (\d+)(?=  )', text)
    return {n: page[y * T:(y + h) * T, x * T:(x + w) * T]
            for n, x, y, w, h in ((n, *map(int, at)) for n, *at in spots)}


if __name__ == '__main__':
    made = pieces()
    write(made)
    read = load()
    assert list(read) == list(made) and all((read[n] == made[n]).all() for n in made)
    print(len(made), 'pieces')
