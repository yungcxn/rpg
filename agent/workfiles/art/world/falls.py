"""the falls set: a river that falls over a step in veils and breaks round rocks on the rim.
python3 falls.py -> falls.png falls_height.png falls.txt, then the check that they hold every piece.
drawing code from agent/scratch/world/falls/falls.py (idea b). what falls.txt changes of it, and
why, stands in its head"""
import os
import re
import sys

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
import land
import rock

HERE = land.HERE
C, PAL, TAU, T = land.C, land.PAL, 2 * np.pi, 16
INK, WINE, NAVY, RUST, BLUE, SKY, SNOW = (C[n] for n in 'ink wine navy rust blue sky snow'.split())
FRAMES, FALL, WIDE = 4, 8, 32                           # frames, px a frame, tiles across the png
STAGGER = (0, 2, 1, 3, 1, 2)                            # frames a repeat runs behind the first one
ROCKS = rock.load()
WET = dict(orange='rust', rust='wine', wine='navy', navy='ink')


def swapped(a, pairs):
    m = np.arange(16, dtype=np.uint8)
    for p, q in pairs.items():
        m[C[p]] = C[q]
    return m[a]


DRY = np.block([[ROCKS['face', i, j][0] for i in range(4)] for j in range(2)])
FACE = swapped(DRY, WET)


# ---- water --------------------------------------------------------------------------------------

def dot(im, y, x, c):
    im[y % im.shape[0], x % im.shape[1]] = c


def tongue(im, x, tip, length, w, bend, colour):
    """a fold of falling water: a round tip below, thin above"""
    for v in range(length):
        q = v / length
        r = w / 2 * min(1, np.sqrt(v / (w * .9) + .15)) * (1 - q ** 1.8)
        cx = x + bend * np.sin(q * 3)
        for i in range(int(round(cx - r)), int(round(cx + r)) + 1):
            dot(im, tip - v, i, colour)


def lanes(seed, wide, high, widths, lengths, gap, step=(9, 24)):
    """one tongue a lane, its neighbours far off in height: nothing lines up"""
    rg = np.random.default_rng(seed)
    x, tip, out = 0., 0, []
    while x < wide - 2:
        w = int(rg.choice(widths))
        tip = (tip + int(rg.integers(*step))) % high
        out.append((x + w / 2, tip, int(rg.integers(*lengths)), w, float(rg.choice([-1, 0, 0, 1]))))
        x += w + int(rg.integers(*gap))
    return out


def veil(seed=6, wide=80):
    """a thin bright cloth of water, 32 px high and endless: long fine folds, a few glints"""
    im = np.full((32, wide), SKY, np.uint8)
    for x, tip, l, w, b in lanes(seed, wide, 32, (1, 1, 2, 2, 3), (22, 31), (1, 5)):
        tongue(im, x, tip, l, w, 1.6 * b, BLUE)
    for x, tip, l, w, b in lanes(seed + 1, wide, 32, (1, 1, 2, 2), (14, 28), (4, 10)):
        tongue(im, x, tip, l, w, 1.6 * b, SNOW)
    return np.stack([np.roll(im, FALL * f, 0) for f in range(FRAMES)])


def edge(sheet, seed=1):
    """the veil's left border: it hangs a little out and in, runs down with the water, a wet dark
    line on the rock beside it"""
    y = np.arange(32)
    rg = np.random.default_rng(seed)
    e = 8 + 1.3 * np.sin(y / 32 * TAU + seed) + 1.1 * np.sin(y / 16 * TAU + seed * 2)
    e = np.round(e).astype(int)
    o = np.zeros((FRAMES, 32, T), np.uint8)
    for f in range(FRAMES):
        for r in range(32):
            run = (r - FALL * f) % 32
            at = e[run]
            o[f, r, at:] = sheet[f, r, at:T]
            o[f, r, at] = SNOW if run % 13 < 8 else SKY
            o[f, r, at - 1] = INK
            o[f, r, max(0, at - 4):at - 1] = WINE
    return o


def brink(a, calm=5, wide=80):
    """the first row of the face: smooth as glass where the river bends over, a glint on the bend,
    torn `calm` px and more below it"""
    a = a[:, :T].copy()
    x, yy = np.arange(wide), np.arange(T)[:, None]
    rg = np.random.default_rng(8)
    wave = sum(np.sin(x / wide * TAU * m + rg.uniform(0, TAU)) / m ** .5 for m in (2, 3, 5, 7))
    w = np.round(2 + 1.1 * wave).astype(int).clip(0, 5)[:a.shape[2]]
    lit = (np.sin(x / wide * TAU * 4 + 2) + np.sin(x / wide * TAU * 7) > -.5)[:a.shape[2]]
    for q in a:
        wet = np.isin(q, (SKY, BLUE, SNOW, NAVY))
        q[:] = np.where(wet & (yy < calm + 2 * w), swapped(q, dict(snow='sky', navy='blue')), q)
        q[wet & (yy < 2 + w)] = SKY
        q[wet & (yy == 2 + w) & lit] = SNOW
    return a


def pull(seed=3, wide=2, down=4):
    """the last row of the river: his dashes stand up and run for the rim"""
    o = np.full((FRAMES, T, wide * T), SKY, np.uint8)
    for f in range(FRAMES):
        rg = np.random.default_rng(seed)
        for x in range(2, wide * T - 3, 3):
            y, l = int(rg.integers(0, 16)), int(rg.integers(3, 8))
            if rg.random() < .8:
                for v in range(l):
                    dot(o[f], y + v + down * f, x + int(rg.integers(0, 2) if v == 0 else 0), BLUE)
    return o


def head_of(im, x, y, r, rough, wrap):
    """one round head of foam over what is there: white, its shade, a line under it"""
    h, w = im.shape
    yy, xx = np.mgrid[0:h, 0:w]
    dx = (xx - x + w / 2) % w - w / 2 if wrap else xx - x
    d = np.hypot(dx, (yy - y) * rough)
    im[(d <= r + 1) & (d > r) & (yy > y) & (im > 0)] = BLUE
    im[d <= r] = SKY
    im[(d <= r) & (np.hypot(dx + 1, (yy - y + 1.6) * rough) <= r - .4)] = SNOW


def foam(seed=4, wide=64, n=14):
    """round heads side by side, the back ones first; each swells in its own beat"""
    o = np.zeros((FRAMES, T, wide), np.uint8)
    for f in range(FRAMES):
        rg = np.random.default_rng(seed)
        heads = sorted((8 + int(rg.integers(-2, 3)), i * wide / n + rg.uniform(-1.5, 1.5),
                        rg.uniform(2.4, 4.8), rg.random()) for i in range(n))
        for y, x, r, p in heads:
            head_of(o[f], x, y, r + .9 * np.sin(TAU * (f / FRAMES + p)), 1.15, True)
    return o


def foam_end(seed=9):
    """where the foam ends on the left: smaller and smaller heads"""
    o = np.zeros((FRAMES, T, 2 * T), np.uint8)
    for f in range(FRAMES):
        rg = np.random.default_rng(seed)
        for x, y, r in ((26, 8, 5.), (20, 6, 5.), (13, 9, 4.), (24, 11, 4.), (7, 8, 3.)):
            head_of(o[f], x - 1, y, r + .8 * np.sin(TAU * (f / FRAMES + rg.random())), 1.15, False)
    return o


def ring(wide=2):
    """the push in the water below: a bowed line that runs off down the river, 4 px a frame"""
    w = wide * T
    o = np.zeros((FRAMES, T, w), np.uint8)
    x = np.arange(w) + .5
    b = np.round(1.5 - 1.7 * np.cos(x / w * TAU) + .4 * np.sin(x / w * TAU * 2)).astype(int)
    for f in range(FRAMES):
        for i in range(3 + f, 29 - 2 * f):
            if i not in (20, 21, 22)[:f + 1]:
                o[f, 4 * f + b[i].clip(0, 3), i] = SNOW
    return o


def drip():
    """what still runs down the bare rock: one thread, the same again after 32 px"""
    o = np.zeros((FRAMES, 32, T), np.uint8)
    for f in range(FRAMES):
        for v in range(19):
            dot(o[f], 5 - v + FALL * f, 3, SNOW if v < 5 else SKY if v < 13 else BLUE)
    return np.tile(o, (1, 2, 1))         # 64 px: the next sprite down is on the same frame


# ---- the rocks on the rim ----------------------------------------------------------------------

def stone(at_top, below, tall, seed, middle, closes=False, isle=False):
    """bare rock between two veils, 7 rows of tiles: 0 the stone over the rim, 1 2 the face narrows,
    3 4 straight, 5 6 the foot; 5 goes on from 2 as 3 does. at_top, below = px wide, middle = the
    px column its middle lies in. -> px, heights"""
    rg = np.random.default_rng(seed)
    top, h = 16, 7 * T
    y = np.arange(h)
    q = np.clip((y - top) / 32, 0, 1)
    half = (at_top + (below - at_top) * q * q * (3 - 2 * q)) / 2
    if closes:
        half = half * np.clip((h - 10 - y) / 22, 0, 1) ** .6
    far = .5 if closes else 1.2
    left = middle - half + far * np.sin(y / 32 * TAU + seed) + .6 * np.sin(y / 16 * TAU + seed)
    right = middle - 1 + half + far * np.sin(y / 32 * TAU + seed + .6)
    right += .6 * np.sin(y / 16 * TAU + seed + 1)
    if closes:                                          # the tip in one column of tiles
        lean = 5 * np.clip((y - 60) / 40, 0, 1)
        left, right = left + lean, right + lean
    for side, sign in ((left, -1), (right, 1)):         # corners of the rock push the water aside
        at = top + 12
        while at < 40:
            long, far = min(int(rg.integers(9, 17)), 48 - at), rg.uniform(1, 2.8)
            side[at:at + long] += sign * far * np.linspace(1, 0, long)
            at += long + int(rg.integers(3, 12))
    left, right = np.round(left).astype(int), np.round(right).astype(int)
    im, high = np.zeros((h, 80), np.uint8), np.zeros((h, 80), int)
    for r in range(top, h):
        a, b, v = left[r], right[r], r % 32
        if b - a < 1:
            if closes and r < h - 8 and r * 7 % 5 < 4:
                im[r, a:a + 2] = SNOW
            continue
        im[r, a:b + 1] = FACE[r % 32, np.arange(a, b + 1) % 64]
        im[r, a] = NAVY if im[r, a] != INK else INK
        im[r, b] = INK
        im[r, b - 1] = NAVY
        high[r, a:b + 1] = T - r % T
        im[r, a - 1] = SNOW if v % 19 < 16 else SKY
        im[r, b + 1] = SNOW if (v + 9) % 17 < 13 else SKY
    if not closes:
        for x in range(left[-1], right[-1] + 1):
            k = int(rock.WAVE[0][x % 16])
            im[h - 3 - k:h - 1, x] = WINE
            im[h - 2, x] = INK
            im[h - 1, x] = SNOW if (x * 3 + x // 5) % 9 < 5 else SKY
            high[h - 1, x] = 0
    a, b = left[top], right[top]
    if isle:
        meadow(im, a, b - a + 1, top, tall, seed)
    else:
        step = np.repeat(np.random.default_rng(seed).integers(-1, 2, b - a + 1), 5)[:b - a + 1]
        crown(im, high, a, b - a + 1, top, tall, step, seed)
    return im, high


def meadow(im, x0, w, top, tall, seed):
    """a bit of the high land left standing in the river: grass, and its lip below"""
    rg = np.random.default_rng(seed + 9)
    mid = (np.arange(w) + .5) / w
    up = tall * np.clip(np.sin(np.pi * mid), 0, 1) ** .45
    up = np.round(up + np.repeat(rg.integers(-1, 2, w), 3)[:w] * .7).astype(int)
    fringe = np.repeat(rg.integers(2, 5, w), 2)[:w] + rg.integers(0, 2, w)
    for i in range(w):
        a, b = max(1, top - up[i]), top + 1
        im[a:b, x0 + i] = C['lime']
        im[b:b + fringe[i], x0 + i] = C['green']
        im[b + fringe[i]:b + fringe[i] + 2, x0 + i] = INK
        im[a, x0 + i] = C['orange']
        im[a - 1, x0 + i] = SNOW
    for side, i in ((-1, 0), (1, w - 1)):
        for y in range(top - up[i], top + 2):
            im[y, x0 + i + side] = C['orange'] if y < top - 1 else SNOW


def crown(im, high, x0, w, top, tall, step, seed):
    """the top of a rock that stands out of the river, lit from the left"""
    mid = (np.arange(w) + .5) / w
    up = tall * np.clip(np.sin(np.pi * mid), 0, 1) ** .4 * (.8 + .2 * np.sin(mid * 9 + seed))
    up = np.round(up).astype(int)
    for i in range(w):
        a, b = top - up[i] + 1, top + step[i] + 2
        for y in range(a, b):
            q = (y - a) / max(1, b - a)
            l = q * 1.1 + mid[i] * .5 + .22 * np.sin(i * .9 + y * .7 + seed)
            im[y, x0 + i] = (C['orange'], RUST, WINE, NAVY)[sum((l >= .38, l >= .95, l >= 1.35))]
            high[y, x0 + i] = T - y % T
        im[a - 1, x0 + i] = INK
        if i % 5 < 3:
            im[b, x0 + i] = INK
    for side, i in ((-1, 0), (1, w - 1)):
        for y in range(top - up[i], top + 1):
            im[y, x0 + i + side] = INK
            if (y + i) % 6 < 4:
                im[y, x0 + i + side * 2] = SNOW


# ---- the set ----------------------------------------------------------------------

HEAD = """falls: a river that falls over a step in veils and breaks round rocks on the rim.
made by falls.py, never by hand. read a line as in land.txt: name tx ty w h, then words two spaces
apart; a line that starts blank goes on. words here:
  frames 4       four frames of 4 ticks, h / 4 rows each, one under the other; frames 4 across: side
                 by side
  cell x y same [piece] X Y   that tile is empty in falls.png: it is tile X Y of that piece (mirror:
                 mirrored)
"""
RULES = """
a fall: rim = its first row of face, h rows of face, foot = the first row under it, a to b = the
columns the river's edges run through above; below they run one column further out or more.
s(x) = 0 2 1 3 1 2 by (x - a) div 5: how many frames that repeat runs behind the first
  row rim - 1    pull in a+1 .. b-1, its two columns in turn, every other pair mirrored, s(pair)
                 frames behind
  row rim        a: rock:lip, brink_edge over it. b the same, brink_edge mirrored. between: brink,
                 column (x - a) mod 5, s(x) frames behind
  rows below     a and b: rock:face, on the last row rock:foot, edge over it. between: veil, column
                 (x - a) mod 5, s(x) frames behind. veil and edge scroll 8 px a frame: an odd row of
                 the face is the same drawing two frames ahead
  rows foot, +1  ring over the water in a .. b, its two columns in turn; by hash a pair is mirrored
                 and some frames ahead; three of four pairs, of those half in the second row too
  isle, slim     over the veil, row 0 on row rim - 1. rows 0 1 2 5 6 for h = 4, all seven for 6.
                 isle's middle column in rows 2 to 5 is rock:face column 2, wet: swap orange=rust
                 rust=wine wine=navy navy=ink
  flat sprites   drip down bare rock from row rim + 1; foam_end left of the foam and mirrored right
                 of it, foam between them, 7 px over the foot row, never before isle. a sprite's
                 frame goes by x + y: foam comes again every 64 px, drip every 64 px down
  drops          code: px thrown up from the foot, see falls.zig Spray
no shade of the cliff on the water. what differs from the accepted picture (212 tiles there):
  isle stands half a tile aside: its middle column needs no tile of its own
  the right edge is the left one mirrored; pull is 2 columns wide for 5, ring 2 for 4
  foam lies 7 px off the tiles, so one row high for two, and comes again after 4 tiles for 5; its
  ends have two heads less, foam covers them. slim's tip leans 5 px, into one column of tiles
"""


def framed(a, wide, across=False):
    """frames x rows x columns -> one piece"""
    assert a.shape[2] == wide * T and a.shape[1] % T == 0, a.shape
    return np.concatenate(list(a), 1 if across else 0)


def draw():
    """name -> px, heights, words"""
    sheet = veil()
    side = edge(sheet)
    out = {}

    def add(name, a, *words, high=None):
        out[name] = a, np.zeros(a.shape, int) if high is None else high, words
    add('veil', framed(sheet[:, :T], 5), 'flat', 'frames 4')
    add('brink', framed(brink(sheet), 5), 'flat', 'frames 4')
    add('edge', framed(side[:, :T], 1), 'flat', 'frames 4', 'mirror')
    add('brink_edge', framed(brink(side), 1), 'flat', 'frames 4', 'mirror')
    add('pull', framed(pull(), 2), 'flat', 'frames 4', 'mirror')
    add('ring', framed(ring(), 2), 'flat', 'frames 4', 'mirror')
    add('foam', framed(foam(), 4), 'flat', 'frames 4')
    add('foam_end', framed(foam_end(), 2), 'flat', 'frames 4', 'mirror')
    add('drip', framed(drip(), 1, True), 'flat', 'frames 4 across')
    for name, x, w, how in (('isle', 1, 3, (38, 32, 13, 1, 40, False, True)),
                            ('slim', 1, 2, (24, 14, 10, 2, 32, True))):
        a, high = stone(*how)
        assert not np.delete(a, np.s_[x * T:(x + w) * T], 1).any(), (name, 'is wider')
        a, high = a[:, x * T:(x + w) * T].copy(), high[:, x * T:(x + w) * T].copy()
        if name == 'isle':                              # the wet rock.face paint, by falls.zig
            for r in range(2, 6):
                assert (a[r * T:r * T + T, T:2 * T] == FACE[r % 2 * T:][:T, 32:48]).all()
                a[r * T:r * T + T, T:2 * T] = 0
                high[r * T:r * T + T, T:2 * T] = 0
        add(name, a, 'flat', 'mirror', high=high)
    return out


def write():
    """each tile once: one that is there already, or mirrored, is only named"""
    seen, lines, drawn, used = {}, [], 0, np.zeros((40, WIDE), bool)
    art, tall = (np.zeros((40 * T, WIDE * T), kind) for kind in (np.uint8, int))
    pieces = draw()
    place = {}
    for name in sorted(pieces, key=lambda n: (-pieces[n][0].shape[0], n)):
        h, w = (v // T for v in pieces[name][0].shape)
        x, y = next((x, y) for y in range(40) for x in range(WIDE - w + 1)
                    if not used[y:y + h, x:x + w].any())
        used[y:y + h, x:x + w] = True
        place[name] = x, y, w, h
    for name, (a, high, words) in pieces.items():
        tx, ty, w, h = place[name]
        named = []
        for j in range(h):
            for i in range(w):
                at = np.s_[j * T:j * T + T, i * T:i * T + T]
                px, up = a[at], high[at]
                if not px.any():
                    continue
                key, back = (q.tobytes() + z.tobytes() for q, z in ((px, up), (px[:, ::-1],
                                                                               up[:, ::-1])))
                if key in seen or back in seen:
                    how, (of, x, y) = ('same', seen[key]) if key in seen else ('mirror', seen[back])
                    named.append(f'cell {i} {j} {how} {of} {x} {y}')
                else:
                    seen[key] = name, i, j
                    art[ty * T + j * T:, tx * T + i * T:][:T, :T] = px
                    drawn += 1
                tall[ty * T + j * T:, tx * T + i * T:][:T, :T] = up
        lines.append(land.wrapped(f'{name} {tx} {ty} {w} {h}', [*words, *named]))
    rows = np.flatnonzero(used.any(1))[-1] + 1
    im = Image.fromarray(art[:rows * T], 'P')
    im.putpalette(PAL.ravel().tolist())
    im.save(HERE + 'falls.png', transparency=0, optimize=True)
    lift = np.zeros((rows * T, WIDE * T, 4), np.uint8)
    lift[..., 0], lift[..., 3] = tall[:rows * T], np.where(tall[:rows * T] > 0, 255, 0)
    Image.fromarray(lift, 'RGBA').save(HERE + 'falls_height.png', optimize=True)
    open(HERE + 'falls.txt', 'w').write(HEAD + '\n' + '\n'.join(lines) + '\n' + RULES)
    print(drawn, 'tiles drawn,', sum(w * h for _, _, w, h in place.values()), 'taken')


def load():
    """the three files back: name -> px, heights"""
    art, high = (np.array(Image.open(f'{HERE}falls{n}.png')) for n in ('', '_height'))
    text = re.sub(r'\n {5}(?=\S)|\n {4}(?=\S)', '  ', open(HERE + 'falls.txt').read())
    at = {m[1]: [int(v) for v in m.groups()[1:]]
          for m in re.finditer(r'(?m)^(\w+) (\d+) (\d+) (\d+) (\d+)(?=  )', text)}
    out = {}
    for name, (tx, ty, w, h) in at.items():
        box = np.s_[ty * T:(ty + h) * T, tx * T:(tx + w) * T]
        a, up = art[box].copy(), high[box][..., 0].astype(int)
        for x, y, how, of, u, v in re.findall(
                r'  cell (\d+) (\d+) (same|mirror) (\w+) (\d+) (\d+)',
                re.search(rf'(?m)^{name} \d.*', text)[0]):
            x, y, u, v = map(int, (x, y, u, v))
            px = art[(at[of][1] + v) * T:, (at[of][0] + u) * T:][:T, :T]
            a[y * T:y * T + T, x * T:x * T + T] = px if how == 'same' else px[:, ::-1]
        out[name] = a, np.where(a > 0, up, 0)
    return out


def check():
    want, got = draw(), load()
    assert list(want) == list(got)
    for name in want:
        assert (want[name][0] == got[name][0]).all() and (want[name][1] == got[name][1]).all(), name
    print('the files hold every piece px for px')


if __name__ == '__main__':
    write()
    check()
