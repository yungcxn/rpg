"""the weeping cherry at the mouth of the sakura wood: a standing tree, the tails that hang free.
draws cherry.png, cherry_height.png, cherry.txt, reads them back, lays the picked picture from them.
python3 cherry.py         draw, write, check
python3 cherry.py bite    shift every piece by a px, one at a time: the px that differ must rise
python3 cherry.py sway    the tails in calm and gust, a strip to look at"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import label

sys.dont_write_bytecode = True
import land
from land import (C, FLOWERS, PAL, PICKS, ROOT_DIR, TAU, TONE, Set, Writer, cell, column_height,
                  grow, indexed, onto, rim, same, swapped, tiles, wrapped)

FILE = land.HERE + 'cherry'
RELAID = ROOT_DIR + 'agent/scratch/world/cut/cherry/'
SEED, SIZE = 5, 1.9
WIDE, HIGH = int(58 * SIZE) + 12, int(70 * SIZE) + 8
TONES = TONE | {'deep': dict(snow='purple', peach='navy', orange='navy')}
BLOOM = {t: [swapped(f, pairs) for f in FLOWERS] for t, pairs in TONES.items()}
DARK = [C[c] for c in ('clear', 'ink', 'navy', 'wine')]


# drawing: the picked tree, from its own code (scratch/world/style/sakura.py, weep)

def bough(im, points, thick, thin):
    p = np.array(points, float)
    t = np.linspace(0, len(p) - 1, 60)
    xs, ys = (np.interp(t, range(len(p)), p[:, i]) for i in (0, 1))
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
    for x, y, k in zip(xs, ys, np.linspace(thick, thin, 60)):
        r = max(.6, k / 2)
        here = np.hypot(xx - x, yy - y) <= r
        im[here] = C['wine']
        if k > 3:
            im[here & (xx - x < -r * .35)] = C['rust']


def bark(w, h, seed, flare):
    """banded across, never grooved along; long splits only at the root"""
    rg = np.random.default_rng(seed + 9)
    wide = w + 2 * flare + 6
    im = np.zeros((h, wide), np.uint8)
    yy, xx = np.mgrid[0:h, 0:wide] + .0
    root = np.exp(-(h - 1 - yy) / max(5, flare * .9))
    half = w / 2 * (1 + .05 * np.sin(yy / (w * .55 + 4) + seed)) + root * flare
    u = (xx - wide / 2 + .5) / half
    toe = np.array([rg.integers(0, 3 + w // 12) for _ in range(wide)])
    step = 3 + w // 10
    toe = toe[(xx // step * step).astype(int) % wide]
    m = (abs(u) < 1) & (h - 1 - yy >= toe * (root > .4) * (.4 + abs(u))
                        + 2.5 * (abs(u) > .8) * min(1, flare / 6))
    im[m] = C['wine']
    im[m & (u < -.52 + .06 * np.sin(yy / 5 + seed))] = C['rust']
    im[m & (u > .62 + .08 * np.sin(yy / 6 + seed * 2))] = C['navy']
    fold = np.round(u * (w / 7))
    near = abs(u * (w / 7) - fold) * half / (w / 7) < .6 + .5 * root
    im[m & near & (root > .12) & (u > -.9)] = C['ink']
    y = 5 + rg.integers(0, 3)
    while y < h - flare * 1.5:
        q, l = rg.uniform(-.75, .35), rg.uniform(.16, .38)
        rg.integers(0, 4)
        dash = m & (np.round(yy + min(5, w * .09) * u * u) == y) & (abs(u - q) / l < 1)
        im[dash] = C['orange']
        im[dash & (u > -.05)] = C['rust']
        y += int(rg.integers(4, 8))
    return rim(im)


def mass(im, puffs, seed, dens):
    """flowers from the back to the front, white where a puff looks at the light"""
    rg, laid = np.random.default_rng(seed), []
    for i, (x, y, rx, ry) in enumerate(puffs):
        for _ in range(int(rx * ry * dens)):
            a, r = rg.uniform(0, TAU), np.sqrt(rg.random())
            ux, uy = np.cos(a) * r, np.sin(a) * r
            k = -.6 * ux - .8 * uy + rg.normal(0, .16)
            tone = 3 if k > .34 else 2 if k > -.08 else 1 if k > -.52 else 0
            name = ('deep', 'dark', 'mid', 'light')[tone]
            laid.append((tone * .55 + rg.random() + i * .02, x + ux * rx, y + uy * ry, name))
    for _, x, y, tone in sorted(laid):
        f = BLOOM[tone][int(rg.integers(0, 3)) if rg.random() < .5 else int(rg.integers(3, 5))]
        f = f[:, ::-1] if rg.random() < .5 else f
        onto(im, f, x - f.shape[1] / 2, y - f.shape[0] / 2)


def strand(under, x, y0, l, seed):
    """one hanging twig alone; its wood passes behind the flowers that are there already"""
    rg, out, l = np.random.default_rng(seed), np.zeros_like(under), float(l)
    for i in range(int(l)):
        t = i / l
        xx, y = int(round(x + np.sin(i * .09 + seed) * 1.6)), int(y0 + i)
        now = out[y, xx] or under[y, xx]
        if now in DARK:
            out[y, xx] = C['wine']
        if i % (3 if t < .6 else 4) == 0:
            tone = ('dark', 'mid', 'light', 'mid')[(i // 3 + seed) % 4]
            f = BLOOM[tone][3 if rg.random() < .5 * (1 - t * .5) else 4]
            if rg.random() < .18 * (1 - t):
                f = BLOOM['light'][rg.integers(0, 3)]
            onto(out, f, xx - f.shape[1] / 2 + rg.integers(-1, 2), y - 1)
    return out


def drawn():
    """the layers without their common ink: trunk, wood, blossom, strands from the left"""
    rg = np.random.default_rng(SEED)
    trunk = np.zeros((HIGH, WIDE), np.uint8)
    middle, w, h = WIDE / 2, int(9 * SIZE), int(36 * SIZE)
    a = bark(w, h, SEED, int(6 * SIZE))
    onto(trunk, a, middle - a.shape[1] / 2, HIGH - a.shape[0] - 1)
    wood = trunk.copy()
    top = HIGH - h + 2
    ends = [(-.40, -.30), (-.2, -.52), (.06, -.60), (.28, -.46), (.42, -.24)]
    for x, y in ends:
        bough(wood, [(middle + x * w * .4, top + 5),
                     (middle + x * WIDE * .45, top + y * HIGH * .18),
                     (middle + x * WIDE * .92, top + y * HIGH * .55)], w * .5, 1.2)
    blossom = np.zeros_like(wood)
    mass(blossom, [(middle + x * WIDE * .62, top + y * HIGH * .52, 8 * SIZE, 4 * SIZE)
                   for x, y in ends], SEED, .42)
    im = np.where(blossom, blossom, wood)
    strands = []
    for i, x in enumerate(np.linspace(-.44, .44, int(13 * SIZE))):
        y = top - HIGH * .30 * np.sqrt(1 - (x / .5)**2) + 3
        l = (HIGH * .30 + HIGH * .22 * abs(x) * 2) * rg.uniform(.8, 1.1)
        strands.append(strand(im, middle + x * WIDE, y, l, i + SEED * 7))
        onto(im, strands[-1], 0, 0)
    return trunk, wood, blossom, strands


# the cut: the tails two by two, so each is a tile wide; all else stands

PAIRS = ((0, 1), (2, 3), (4, 5), (6, 7), (15,), (16, 17), (18, 19), (20, 21), (22, 23))


def edge(a):
    return grow(a > 0) & (a == 0)


def heights(trunk, wood, stands):
    """px over the ground for the wood in one piece with the trunk: what hangs over it is no height,
    as with every crown of the land"""
    seen = (stands == np.pad(wood, 1)) & (stands > 0)
    parts = label(seen)[0]
    seen = parts == np.bincount(parts[seen]).argmax()
    seen |= grow(seen) & (stands == 1)
    rows = np.arange(stands.shape[0])[:, None]
    feet = np.flatnonzero(stands.any(1))[-1]
    trunk = np.pad(trunk, 1)
    high = np.where(trunk > 0, column_height(trunk), feet - rows)
    return np.where(seen, high, 0).astype(np.uint8)


def cut():
    """the standing tree, its heights, the tails from the left: all on the whole tree's px. a tail
    starts a row under the last blossom or wood it touches; where something else covers it in the
    picture it has no px"""
    trunk, wood, blossom, strands = drawn()
    held = grow((wood > 0) | (blossom > 0))
    rows, start = np.arange(HIGH)[:, None], {}
    for pair in PAIRS:
        touch = np.any([held & (strands[i] > 0) for i in pair], 0).any(1)
        start |= dict.fromkeys(pair, np.flatnonzero(touch)[-1] + 1 if touch.any() else 0)
    uppers = [np.where(rows < start.get(i, HIGH), s, 0) for i, s in enumerate(strands)]
    stands = np.where(blossom, blossom, wood)
    for s in uppers:
        onto(stands, s, 0, 0)
    stands = rim(stands)
    at_rest, tails = stands.copy(), []
    for pair in PAIRS:
        a = np.zeros_like(wood)
        for i in pair:
            onto(a, strands[i] - uppers[i], 0, 0)
        a[np.any(uppers[pair[-1] + 1:], 0)] = 0
        a = np.pad(a, 1)
        ink = edge(a) & (at_rest < 2)
        ink[:start[pair[0]] and start[pair[0]] + 1] = False
        a[ink] = 1
        tails.append(a)
        onto(at_rest, a, 0, 0)
    return stands, heights(trunk, wood, stands), tails


# the set, written and read as land.py does

HEAD = """cherry: the lone weeping cherry at the mouth of the sakura wood, once.
made by cherry.py, never by hand. read a line as in land.txt: name tx ty w h, then words two spaces
apart; a line that starts blank goes on. words here:
  stands n      n = the feet row, px from the piece's top; under the piece for the tails, they hang
                in front of the trunk that stands there: all pieces sort as one, at the tree's foot
  sways top     the top row stays, the lowest moves most, as the land's strands; what is left of a
                strand over a tail is in the crown and stays still
  box x y w h   the art's own px inside its tiles
  cherry_height.png holds the trunk and its boughs; blossom and tails have no height"""
TREE_HEAD = """
the tree: x y in px from its foot, x the middle of the piece's box, y its lowest row; the tails
  over the tree, the last one in front. between two tails the ink is left out where the picture
  shows the other one's flowers"""
SWAY_HEAD = """
the sway, code: each tail has its own phase, about a radian from the next one's. row r of h leans
  t = r / h: 1.7 t sin(..) px of its own; a gust adds 9 t t px, a short tail less: h / 7 at most.
petals: the land's falling and petal, all the time; nothing of them is in the tree's picture"""


def boxed(a):
    ys, xs = np.nonzero(a)
    return np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


class Pieces(Writer):
    def write(self):
        at, art, high = self.pack()
        im = Image.fromarray(art, 'P')
        im.putpalette(PAL.ravel().tolist())
        im.save(FILE + '.png', transparency=0, optimize=True)
        rgba = np.zeros((*high.shape, 4), np.uint8)
        rgba[..., 0], rgba[..., 3] = high, np.where(high > 0, 255, 0)
        Image.fromarray(rgba, 'RGBA').save(FILE + '_height.png', optimize=True)
        size = {n: (b.shape[1] // 16, b.shape[0] // 16) for n, b, _, _ in self.pieces}
        with open(FILE + '.txt', 'w') as f:
            for name, words in self.lines:
                place = map(str, (name, *at[name], *size[name])) if name in at else [name]
                f.write((wrapped(' '.join(place), words) if name else words) + '\n')


def draw():
    stands, high, tails = cut()
    s = Pieces()
    s.head(HEAD)
    s.head(TREE_HEAD)
    here = boxed(stands)
    foot, middle = here[0].stop - 1, stands.shape[1] // 2
    arts, places = {'weeping': stands} | {f'tail{i}': a for i, a in enumerate(tails)}, []
    for name, a in arts.items():
        y, x = boxed(a)
        places.append(f'{name} at {x.start + (x.stop - x.start + 1) // 2 - middle} '
                      f'{y.stop - 1 - foot}')
    s.made('weeping tree', *places)
    for name, a in arts.items():
        box = boxed(a)
        s.add(name, a[box], 'once', 'stands feet', *['sways top'] * (name != 'weeping'),
              height=high[box] if name == 'weeping' else None)
        words = s.pieces[-1][3]
        top = next((int(w.split()[2]) for w in words if w.startswith('box')), 0)
        words[1] = f'stands {top + foot - box[0].start}'
    s.head(SWAY_HEAD)
    s.write()


class Kit(Set):
    """every piece by name, from cherry.png and cherry.txt alone; shift: one piece a px off"""

    def __init__(self, shift=None):
        self.p, self.height, self.tree_at, self.shift = {}, {}, [], shift
        self.art = np.array(Image.open(FILE + '.png'))
        self.high = np.array(Image.open(FILE + '_height.png'))[..., 0]
        for line in open(FILE + '.txt').read().replace('\n     ', '  ').split('\n'):
            if line.startswith('weeping tree  '):
                self.tree_at = [(w.split()[0], *map(int, w.split()[2:]))
                                for w in line.split('  ')[1:]]
            elif line and line[0] != ' ':
                self.read(line)

    def lay(self, im, x, foot, lean=lambda name, a: a):
        for name, dx, dy in self.tree_at:
            a = self.p[name]
            h, w = a.shape
            b = lean(name, a)
            onto(im, b, x + dx - (w + 1) // 2 - (b.shape[1] - w) // 2, foot + dy - h + 1)


FOOT, HIM = (70, 147), (108, 116)


def picture(kit, lean=lambda name, a: a):
    im = np.full((150, 140), C['lime'], np.uint8)
    kit.lay(im, *FOOT, lean)
    onto(im, cell(57, 0, 1, 2), *HIM)
    return im


def differ(kit):
    im = picture(kit)
    return int((im != indexed(PICKS + 'sakura-tree.png')).sum()), im


def check():
    kit = Kit()
    drawn_tiles = [t for _, _, t in tiles(kit.art) if t.any()]
    twice = len(drawn_tiles) - len({same(t) for t in drawn_tiles})
    long = [l for l in open(FILE + '.txt') if len(l) > 101]
    n, im = differ(kit)
    os.makedirs(RELAID, exist_ok=True)
    Image.fromarray(PAL[im]).save(RELAID + 'sakura-tree.png')
    for name, a in kit.p.items():
        print(name, *a.shape[::-1])
    print('new tiles', len(drawn_tiles), ' equal, mirrored or recoloured:', twice)
    print('sakura-tree px that differ:', n)
    ok = not (n or twice or long)
    print('check', 'ok' if ok else 'failed')
    return ok


def bite():
    names = [*Kit().p]
    rise = {n: differ(Kit(n))[0] for n in names}
    print(*(f'{n} {d}' for n, d in rise.items()), sep='\n')
    return all(rise.values())


def leaning(f, gust):
    def lean(name, a):
        if name == 'weeping':
            return a
        h, w = a.shape
        o = np.zeros((h, w + 24), np.uint8)
        for y in range(h):
            t = y / h
            own = 1.7 * t * np.sin(TAU * f / 44 + int(name[4:]) - t * 1.4)
            o[y, 12 + int(round(own - min(9, h / 7) * gust * t * t)):][:w] = a[y]
        return o
    return lean


def sway():
    kit = Kit()
    rows = [np.hstack([picture(kit, leaning(f, g)) for f in range(0, 44, 9)]) for g in (0, .5, 1)]
    Image.fromarray(PAL[np.vstack(rows)]).save(RELAID + 'sway.png')


if __name__ == '__main__':
    mode = sys.argv[1:]
    if mode == ['sway']:
        sway()
    elif mode == ['bite']:
        sys.exit(not bite())
    else:
        draw()
        sys.exit(not check())
