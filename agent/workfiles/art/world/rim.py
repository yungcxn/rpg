"""the rim set of the world: the back edge of high land, where it falls away to the north.
python3 rim.py draws the pieces, writes rim.png, rim_height.png and rim.txt and reads them back.
How: the user's pick (world-edge-heights.png) a tile at a time. A tile is drawn among the
neighbours it can have, so its blades and its ink know how the line goes on; the thin rock at a side
is the rock set's bend_side, a step darker."""
import os
import re

import numpy as np
from PIL import Image

import rock

HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
C, PAL, T = rock.C, rock.PAL, 16
ROCK = rock.load()
LINE = 4                                                # the row the line has at every joint
# a straight edge: (roll, its tufts of blades over the line: first px, wide, tall)
STRAIGHT = dict(
    rim_a=(1.0, ((1, 4, 2), (6, 3, 1), (10, 5, 2))),
    rim_b=(-.9, ((0, 3, 1), (4, 9, 5), (13, 3, 2))),
    rim_c=(.8, ((1, 6, 3), (8, 3, 1), (12, 4, 2))),
    rim_d=(.6, ((0, 4, 2), (5, 4, 1), (9, 7, 4))))
# where the high land starts in each row, and where its top does: the rock lies between the two
OPEN = 99
CORNER = [OPEN] * 3 + [14, 12, 11, 10, 9, 9, 8, 8, 8, 8, 8, 8, 8]
CORNER_TOP = CORNER[:10] + [9, 10, 10, 11, 11, 11]
INNER = [8, 8, 7, 6, 3] + [0] * 11
INNER_TOP = [11, 10, 9, 7, 3] + [0] * 11
SIDE, SIDE_TOP = [8] * T, [11, 10, 10, 9, 9, 9, 9, 9, 10, 11, 10, 9, 9, 9, 10, 11]
# the last side over the lip: from LOW on it is bend_side_low, which widens into the lip's corner
LOW = 7
SIDE_LOW = SIDE_TOP[:6] + [10, 11, 11, 12, 12, 12, 12, 13, 13, 14]
TEXT = """\
rim: the back edge of high land, where it falls away to the north. made by rim.py, never by hand.
read a line as in land.txt: name tx ty w h, then words two spaces apart. laid on the low land's
ground: over the line a clear px shows it and its trees, under it the build draws the high land's
ground into the piece, and the blades in that ground's colours (src/game/art/land/rim.zig).
rim_height.png: alpha = the px is high land (clear ones too), it stands at the land's height; red 0.
laying: every column has a first high row; each is one of these
  straight   rim_a .. rim_d there, either way round, by hash of the place, never one drawing twice
             running
  a step     the column between rows a (top) and b: rim_corner in row a, rim_side in the rows
             between, rim_inner in row b. as named the high end is on the right; on the left: _east
  an end     the land's outer column: rim_corner in the first high row (_east at the east end),
             rim_side down to two rows over the lip's, rim_side_low in the last row over it; from
             the lip's row on the rock set's bend_foot_lip .., mirrored in the east
  rock's bend_side and bend_side_low have their line at the same px, without the blades

"""


def shift(a, dy=0, dx=0):
    return rock.shift(a, dy, dx)


def rows(starts):
    return np.arange(T)[None] >= np.array(starts)[:, None]


def tops(roll, tufts):
    """the line's row in each column: a slow roll, and tufts that stand up over it"""
    x = np.arange(T) + .5
    y = np.round(LINE + 1 - roll * np.sin(np.pi * x / T) * np.sin(x * .42 + roll * 5))
    for first, wide, tall in tufts:
        for i in range(wide):
            blade = np.sin(np.pi * (i + .5) / wide) ** .6 * tall * (.3, 1, .62)[i % 3]
            y[first + i] = min(y[first + i], round(LINE + .6 - blade))
    return np.arange(T)[:, None] >= y[None]


def drawn(high, top, east=False, low=False):
    """the middle tile of a 3 x 3 picture: ink round the top, blades at its line, the west side in
    the sun, the east one in its own shade. high = the land with the rock at its side"""
    yy, xx = np.mgrid[:3 * T, :3 * T] % T
    n, w, e = (top & ~shift(top, *d) for d in ((1, 0), (0, 1), (0, -1)))
    outer = high & ~(shift(high, 1) & shift(high, 0, 1) & shift(high, 0, -1))
    ink = n | w | e
    for m in (n, w, e, outer, ink):
        m[0] = m[:, 0] = m[:, -1] = False
    sun, dark = C['sand'], C['green']
    im = np.zeros(top.shape, np.uint8)
    stone = ROCK['bend_side_low' if low else 'bend_side', 0, 0][0]
    stone = np.tile(stone[:, ::-1] if east else stone, (3, 3))
    body, inward = high & ~top & ~ink & ~outer, -1 if east else 1
    im[body] = rock.DOWN[stone][body]
    im[body & shift(outer, 0, inward) & shift(body, 0, -inward)] = C['ink']
    im[ink | outer] = C['ink']
    if low:
        widens = (yy >= LOW) & (stone > 0)
        im[widens] = stone[widens]
    ink = im > 0
    im[shift(n | w, 1) & top & ~ink & ((yy * 5 + xx * 3) % 16 < 10)] = sun
    im[shift(w, 0, 1) & top & ~ink & ((yy * 5 + xx * 3) % 16 < 10)] = sun
    blades(im, top, ink, sun, dark)
    for d, many in ((1, 9), (2, 6), (3, 3)):
        im[shift(e, 0, -d) & top & ~ink & (yy * 7 % 10 < many)] = dark
    return im[T:2 * T, T:2 * T], high[T:2 * T, T:2 * T]


def blades(im, top, ink, sun, dark):
    """the tip is lit, the foot dark, longest between two tufts; a tall one stands over the line"""
    line = np.where(top.any(0), top.argmax(0), 3 * T)
    beside = np.minimum(np.roll(line, 1), np.roll(line, -1))
    for x in range(T - 2, 2 * T + 2):
        y, near, k = line[x], beside[x], x % T
        if y < T - 1 or y >= 2 * T:
            continue
        tip = y < near
        for q in range(1, 3 + (k * 7 + k // 5 * 3) % 3 + (0 if tip else min(2, y - near))):
            if top[y + q, x] and not ink[y + q, x] and (tip or (k * 5 + q) % 7 < 5):
                if tip and q == 1:
                    im[y + q, x] = sun
                elif q > (2 if tip else 0):
                    im[y + q, x] = dark
        for q in range(min(3, near - y - 1)):
            im[y + q, x] = dark if q or near - y < 4 else sun


def board(cells):
    return np.block([[np.asarray(c) for c in row] for row in cells])


def pieces():
    none, full = np.zeros((T, T), bool), np.ones((T, T), bool)
    flat = np.arange(T)[:, None] >= np.full(T, LINE)[None]
    # the blades of an inner corner end where the side goes up
    short = np.add.outer(np.arange(T), np.maximum(np.arange(T) - 4, 0)) > LINE + 5
    out = {}
    for name, how in STRAIGHT.items():
        m = board([[none] * 3, [flat, tops(*how), flat], [full] * 3])
        out[name] = drawn(m, m)
    for name, *shapes in (('rim_corner', CORNER, CORNER_TOP), ('rim_inner', INNER, INNER_TOP),
                          ('rim_side', SIDE, SIDE_TOP), ('rim_side_low', SIDE, SIDE_LOW)):
        two = []
        for here, side in zip(map(rows, shapes), map(rows, (SIDE, SIDE_TOP))):
            around = [none, side, full]
            two.append(board(dict(rim_corner=[[none] * 3, [none, here, flat], around],
                                  rim_inner=[around, [flat, here, full], [full] * 3])
                             .get(name, [around, [none, here, full], around])))
        low, inner = name == 'rim_side_low', name == 'rim_inner'
        for east in (False, True):
            art, high = drawn(*(m[:, ::-1] if east else m for m in two), east, low)
            if inner:
                shorter = art[:, ::-1] if east else art
                shorter[(shorter == C['green']) & short] = 0
            out[name + '_east' * east] = art, high
    return out


def write(out):
    art = np.concatenate([a for a, _ in out.values()], 1)
    high = np.concatenate([h for _, h in out.values()], 1)
    art = np.pad(art, ((0, 0), (0, 32 * T - art.shape[1])))
    high = np.pad(high, ((0, 0), (0, 32 * T - high.shape[1])))
    page = Image.fromarray(art, 'P')
    page.putpalette(PAL.reshape(-1).tolist())
    page.save(HERE + 'rim.png', transparency=0)
    lift = np.zeros((*high.shape, 4), np.uint8)
    lift[..., 3] = high * 255
    Image.fromarray(lift, 'RGBA').save(HERE + 'rim_height.png')
    lines = [f'{n} {x} 0 1 1  flat' + '  mirror' * (n in STRAIGHT) for x, n in enumerate(out)]
    open(HERE + 'rim.txt', 'w').write(TEXT + '\n'.join(lines) + '\n')


def load():
    """name -> (art, high) from the files alone"""
    art = np.array(Image.open(HERE + 'rim.png'))
    high = np.array(Image.open(HERE + 'rim_height.png'))[..., 3] > 0
    text, out = open(HERE + 'rim.txt').read(), {}
    for n, x, y in re.findall(r'\n(\w+) (\d+) (\d+) 1 1(?= )', text):
        at = np.s_[int(y) * T:int(y) * T + T, int(x) * T:int(x) * T + T]
        out[n] = art[at], high[at]
    return out


def check(out):
    read = load()
    assert len(read) == len(out)
    for n, (art, high) in out.items():
        assert (read[n][0] == art).all() and (read[n][1] == high).all(), n
        assert high[art > 0].all(), (n, 'ink off the land')
    for n, row, at in (('rim_corner', 15, 0), ('rim_side', 15, 0), ('rim_side', 0, 15),
                       ('rim_side_low', 0, 15), ('rim_inner', 0, 15)):
        line = np.flatnonzero(ROCK['bend_side', 0, 0][0][at] == C['ink'])
        for east in ('', '_east'):
            mine = out[n + east][0][row][::-1 if east else 1]
            assert (mine[line] == C['ink']).all(), (n, east, 'joint')
    print(f'{len(out)} tiles')


if __name__ == '__main__':
    made = pieces()
    write(made)
    check(made)
