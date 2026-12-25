"""the water's strokes: one tile of 64 x 64 px in 4 frames side by side, for water only.
python3 water.py     writes water.txt .png _height.png for pack.py

its colours are numbers, not looks: 1 + 5 * kind + rank. kind: 0 a stroke, 1 the dark fleck at its
end, 2 a glint on it; rank: 0 lies in the calmest water already, 4 only where all are drawn. the
shader gives them their colours and says how many show where (src/engine/shader/water.zig)."""
import re

import numpy as np
from PIL import Image

from land import HERE, PAL

SIDE, FRAMES, RANKS, T = 64, 4, 5, 16
STROKE, FLECK, GLINT = (1 + RANKS * kind for kind in range(3))
SWAY = (0, 1, 2, 1), (2, 1, 0, 1), (1, 2, 1, 0), (1, 0, 1, 2)     # px a row is moved, by frame
TEXT = """water: the strokes on all water, a tile of 4 x 4 in 4 frames side by side, that repeats.
made by water.py, never by hand: its colours are numbers, water.py says what they mean

strokes 0 0 16 4  flat
"""


def strokes(rng):
    """x, y, length and two rolls each; every row full, with gaps of 3 to 8 px"""
    out = []
    for y in range(SIDE):
        start = x = int(rng.integers(0, 9))
        while x < start + SIDE - 4:
            n = min(int(rng.integers(4, 13)), start + SIDE - 2 - x)
            if n < 3:
                break
            out.append((x, y, n, rng.random(), rng.random()))
            x += n + int(rng.integers(3, 9))
    return out


def ranked(all_strokes):
    """each next one far from those before it, so the few of a low rank lie spread out"""
    left, order, gap = list(range(1, len(all_strokes))), [0], np.full(len(all_strokes), 1e9)
    while left:
        x, y, n = all_strokes[order[-1]][:3]
        for i in left:
            one = all_strokes[i]
            dx = (one[0] + one[2] / 2 - x - n / 2 + SIDE / 2) % SIDE - SIDE / 2
            dy = (one[1] - y + SIDE / 2) % SIDE - SIDE / 2
            gap[i] = min(gap[i], np.hypot(dx / 3, dy))
        best = max(left, key=lambda i: gap[i] + 1.4 * all_strokes[i][4])
        left.remove(best)
        order.append(best)
    ranks = np.zeros(len(all_strokes), int)
    ranks[order] = np.arange(len(order)) * RANKS // len(order)
    return ranks


def drawn():
    all_strokes = strokes(np.random.default_rng(12))
    ranks = ranked(all_strokes)
    page = np.zeros((SIDE, SIDE * FRAMES), np.uint8)

    def run(frame, x, y, n, index):
        page[y, frame * SIDE + (x + np.arange(n)) % SIDE] = index
    for i in np.argsort(-ranks, kind='stable'):
        (x, y, n, roll, turn), rank = all_strokes[i], ranks[i]
        for frame in range(FRAMES):
            at = x + SWAY[y % 4][frame]
            run(frame, at, y, n, STROKE + rank)
            if roll < .17:
                run(frame, at + n - 2, y, 2, FLECK + rank)
            if roll > .955 and (frame + int(turn * 9)) % FRAMES:
                run(frame, at + 1, y, 2, GLINT + rank)
    return page


def write(page):
    image = Image.fromarray(page, 'P')
    image.putpalette(PAL.reshape(-1).tolist())
    image.save(HERE + 'water.png', transparency=0)
    Image.fromarray(np.zeros((*page.shape, 4), np.uint8), 'RGBA').save(HERE + 'water_height.png')
    open(HERE + 'water.txt', 'w').write(TEXT)


def load():
    """name -> art from the files alone"""
    x, y, w, h = map(int, re.search(r'\nstrokes (\d+) (\d+) (\d+) (\d+)', TEXT).groups())
    art = np.array(Image.open(HERE + 'water.png'))
    return {'strokes': art[y * T:(y + h) * T, x * T:(x + w) * T]}


if __name__ == '__main__':
    made = drawn()
    write(made)
    assert (load()['strokes'] == made).all()
    print('px by rank', *(int(((made > 0) & ((made - 1) % RANKS == r)).sum()) for r in range(RANKS)))
