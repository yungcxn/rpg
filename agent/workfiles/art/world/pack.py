"""the land page: every world set in one simple form for the game (format.txt has the sets' own).
reads <set>.txt .png _height.png, fills in every tile a text only names, packs all pieces anew and
writes assets/land.png, assets/land_elevation.png and src/game/art/land/drawn.zig, then checks the
three files against what the sets' own readers make of the sets, px by px.
python3 pack.py <checkout>     the root of the checkout to write into"""
import importlib
import os
import re
import sys
import tempfile

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
import land

HERE = land.HERE
NAMES, RGB, SHEET = land.NAMES, land.RGB, land.cell
T, WIDE = 16, 256
SETS = [s for s in 'land cherry iron rock bridge weight ends rim falls water air_water'.split()
        if os.path.exists(f'{HERE}{s}.txt')]
NONE = -1                                               # a px without a height
KEPT_OLD = 'lime mid0 mid2 hatch'.split()               # what grounds are made of
WHOLE = {'iron': ['tower']}                             # lays that are one piece, not their parts
# swaps the texts list without a name, in their order
PAINTS = dict(seg=['white'], lamp=['lit'], pylon=['white', 'blue', 'rust'], frame=['back'],
              drift=['grass'], **dict.fromkeys(('foot', 'neck', 'arms'), ['red', 'white', 'blue']))
RAMPED = {'c_his': ['cool']}                            # ends.txt, where which: map wood_night
# words for the code that lays things
DROPPED = re.compile(r'(once|mirror|frames 4( across)?|repeat_[xy]|hangs|by|map|place|box [\d ]+|'
                     r'over cherry|sways top|sixteen single petals .*)$')


class Piece:
    def __init__(self, name, at, sheet=False):
        self.name, (self.tx, self.ty, self.w, self.h), self.sheet = name, at, sheet
        self.stands, self.flat, self.stands_by_height = None, False, False
        self.cells, self.lift = [], []


class Paint:
    """of = a piece's or paint's name; swaps = colour to colour; shared = the name of a swap list
    that several paints may have"""

    def __init__(self, name, of, swaps, outline=False, shared=None):
        self.name, self.of, self.swaps, self.outline = name, of, swaps, outline
        self.shared = shared


def pairs(words):
    return dict(w.split('=') for w in words)


def text_of(name):
    return open(f'{HERE}{name}.txt').read()


# the three dialects: a text to its pieces and paints, in the text's order

def read_words(name):
    """land, cherry, iron, weight, ends, rim, falls: words two spaces apart"""
    out = []
    for line in re.sub(r'\n {5}(?=\S)', '  ', text_of(name)).split('\n'):
        first, *words = line.split('  ')
        head = re.fullmatch(r'(\w+) (\d+) (\d+) (\d+) (\d+)( old)?', first)
        if head:
            out += piece_of_words(head, words)
        elif first and words and words[0].startswith('of '):
            swap = next(w for w in words if w.startswith('swap ')).split()[1:]
            out.append(Paint(first, words[0].split()[1], pairs(swap), 'outline' in words))
            out += ramped(name, first)
    return out


def piece_of_words(head, words):
    piece = Piece(head[1], [int(v) for v in head.groups()[1:5]], bool(head[6]))
    paints, unnamed = [], iter(PAINTS.get(piece.name, []))
    for word in words:
        kind, *rest = word.split()
        if kind == 'stands':
            piece.stands = int(rest[0])
        elif word == 'flat':
            piece.flat = True
        elif kind == 'cell':
            x, y, how, *of, u, v = rest
            source = 'sheet' if how == 'old' else of[0] if of else piece.name
            piece.cells.append((int(x), int(y), source, int(u), int(v), 'm' * (how == 'mirror')))
        elif kind in ('swap', 'red', 'dark', 'pink') and '=' in word:
            look = next(unnamed) if kind == 'swap' else kind
            paints.append(Paint(f'{piece.name}_{look}', piece.name, pairs(rest)))
        else:
            assert DROPPED.match(word), (piece.name, word)
    assert not list(unnamed), piece.name
    return [piece, *paints]


def ramped(name, after):
    """crowns in a ramp another set's text asks for, once the crown's named looks begin"""
    if name != 'land' or after != 'c_his_gold':
        return []
    ramps = dict(re.findall(r'\n  (\w+): (\w+ \w+ \w+ \w+)(?=\n)', text_of(name)))
    own = ramps['own'].split()
    return [Paint(f'{crown}_{look}', crown, dict(zip(own, ramps[look].split())))
            for crown, looks in RAMPED.items() for look in looks]


def read_rock():
    out = []
    for line in text_of('rock').split('\n\n')[0].replace('\n  ', '').split('\n'):
        name, *at = line.split()[:5]
        piece = Piece(name, map(int, at))
        rest = re.sub(r'same (\d+),(\d+)=(\w+):(\d+),(\d+)(:m)?', lambda m: piece.cells.append(
            (int(m[1]), int(m[2]), m[3], int(m[4]), int(m[5]), 'm' * bool(m[6]))) or '', line)
        words = re.sub(r'stands (\d+)', lambda m: setattr(piece, 'stands', int(m[1])) or '', rest)
        words = words.split()[5:]
        piece.flat = 'flat' in words
        for word in set(words) - {'flat'}:
            assert DROPPED.match(word), (name, word)
        out.append(piece)
    return out


def read_bridge():
    out, looks = [], {}
    for line in text_of('bridge').split('\npieces\n')[1].split('\n\nbuilds\n')[0].split('\n'):
        kind, *words = line.split()
        if line[0] != ' ':
            piece, looks = Piece(kind, map(int, words[:4])), {}
            piece.flat, piece.stands_by_height = 'flat' in words, 'stands' in words
            out.append((piece, looks))
        elif kind == 'lift':
            piece.lift = [int(w) for w in words]
        elif kind == 'like':
            for word in words:
                c, r, u, v, flip = re.fullmatch(r'(\d+),(\d+)=(\d+),(\d+)([mt]*)', word).groups()
                piece.cells.append((int(c), int(r), 'page', int(u), int(v), flip))
        elif kind == 'look':
            looks.setdefault(words[0], {}).update(pairs(words[1:]))
        else:
            assert kind == 'dry', line
    return [e for piece, looks in out for e in [piece, *bridge_paints(piece.name, looks)]]


def bridge_paints(name, looks):
    """a far look changes colours of the png too: it replaces what the side's look says of them"""
    near = {k: v for k, v in looks.items() if not k.endswith('_far')}
    far = {f'{n}_far': swaps | v for k, v in looks.items() if k.endswith('_far')
           for n, swaps in near.items() if n.rsplit('_', 1)[0] == k[:-4]}
    way = re.match(r'(?:bow|moon)_(we|ns)_', name)
    return [Paint(f'{name}_{k}', name, v, shared=way and f'{way[1]}_{k}')
            for k, v in (near | far).items()]


READ = dict(rock=read_rock, bridge=read_bridge)


# every piece whole

def tiles_at(a, x, y, w=1, h=1):
    return a[y * T:(y + h) * T, x * T:(x + w) * T]


def load_images(name):
    art = np.array(Image.open(f'{HERE}{name}.png'))
    high = np.array(Image.open(f'{HERE}{name}_height.png')).astype(int)
    given = high[..., 3] > 0 if high.shape[2] == 4 else high[..., 0] > 0
    return art, np.where(given, high[..., 0], NONE)


def turned(a, flip):
    a = a[:, ::-1] if 'm' in flip else a
    return a[::-1] if 't' in flip else a


def fill(piece, name, art, high, by_name):
    at = piece.tx, piece.ty, piece.w, piece.h
    if piece.sheet:
        piece.art = SHEET(*at)
        piece.high = np.full(piece.art.shape, NONE)
        return
    piece.art, piece.high = tiles_at(art, *at).copy(), tiles_at(high, *at).copy()
    for c, r, source, u, v, flip in piece.cells:
        assert not tiles_at(piece.art, c, r).any(), (piece.name, c, r, 'is drawn')
        if source in by_name:
            u, v = u + by_name[source].tx, v + by_name[source].ty
        tile = SHEET(u, v) if source == 'sheet' else tiles_at(art, u, v)
        assert tile.any(), (piece.name, c, r, 'names an empty tile')
        tiles_at(piece.art, c, r)[:] = turned(tile, flip)
        if name == 'rock':                              # the others keep heights at the empty place
            tiles_at(piece.high, c, r)[:] = turned(tiles_at(high, u, v), flip)


def drop_columns(piece):
    """each column of tiles down by its lift, then the rows that stayed empty go"""
    deep = piece.h + -(-max(piece.lift) // T)
    for key, empty in (('art', 0), ('high', NONE)):
        old, new = getattr(piece, key), np.full((deep * T, piece.w * T), empty)
        for c, down in enumerate(piece.lift):
            new[down:down + piece.h * T, c * T:c * T + T] = old[:, c * T:c * T + T]
        setattr(piece, key, new)
    piece.h = np.flatnonzero(piece.art.any(1))[-1] // T + 1
    piece.art, piece.high = piece.art[:piece.h * T], piece.high[:piece.h * T]


def feet(piece):
    """the ground row of the lowest px, as iron.py finds it"""
    row = np.flatnonzero(piece.art.any(1))[-1]
    return int(row + np.maximum(piece.high[row][piece.art[row] > 0], 0).min())


def lay_places(name, thing):
    words = re.search(rf'\nlay {thing}  (.*)', text_of(name))[1].split('  ')
    return {w.split()[0]: [int(v) for v in w.split()[1:]] for w in words}


def join(name, thing, entries):
    """a lay's parts as one piece in the place of the first"""
    places = lay_places(name, thing)
    parts = {e.name: e for e in entries if e.name in places}
    x0, y0 = (min(at[k] for at in places.values()) for k in (0, 1))
    w = max(at[0] - x0 + parts[n].w for n, at in places.items())
    h = max(at[1] - y0 + parts[n].h for n, at in places.items())
    whole = Piece(thing, (0, 0, w, h))
    whole.art, whole.high = np.zeros((h * T, w * T), np.uint8), np.full((h * T, w * T), NONE)
    for n, (x, y) in places.items():
        at, p = (x - x0, y - y0, parts[n].w, parts[n].h), parts[n]
        assert not tiles_at(whole.art, *at).any(), (thing, n, 'lies on another part')
        tiles_at(whole.art, *at)[:], tiles_at(whole.high, *at)[:] = p.art, p.high
    first = lay_first(name, thing)
    whole.stands = (places[first][1] - y0) * T + parts[first].stands
    k = entries.index(parts[first])
    return [e for e in entries[:k] + [whole] + entries[k:] if e.name not in places]


def flatten(entries, paints):
    """a paint of a paint becomes a paint of the piece"""
    for paint in (e for e in entries if isinstance(e, Paint)):
        while paint.of in paints:
            under = paints[paint.of]
            assert not under.outline, (paint.name, 'of an outlined paint')
            twice = {a: paint.swaps.get(b, b) for a, b in under.swaps.items()}
            paint.of, paint.swaps = under.of, paint.swaps | twice
        paint.swaps = {a: b for a, b in paint.swaps.items() if a != b}


def load_set(name):
    entries = READ.get(name, lambda: read_words(name))()
    art, high = load_images(name)
    entries = [e for e in entries
               if isinstance(e, Paint) or not e.sheet or e.name in KEPT_OLD]
    pieces = {e.name: e for e in entries if isinstance(e, Piece)}
    for piece in pieces.values():
        fill(piece, name, art, high, pieces)
        if piece.lift:
            drop_columns(piece)
        if piece.stands_by_height:
            piece.stands = feet(piece)
    for thing in WHOLE.get(name, []):
        entries = join(name, thing, entries)
    flatten(entries, {e.name: e for e in entries if isinstance(e, Paint)})
    return entries


# the page and its table

def place(sets):
    """column by column in a page as high as its highest piece: sets lie from left to right"""
    pieces = [[e for e in entries if isinstance(e, Piece)] for entries in sets.values()]
    rows = max(p.h for of_set in pieces for p in of_set)
    while not place_in(pieces, rows):
        rows += 1
    return rows


def place_in(pieces, rows):
    used, start = np.zeros((rows, WIDE), bool), 0
    for of_set in pieces:
        for p in sorted(of_set, key=lambda p: (-p.h, -p.w)):
            spot = next(((x, y) for x in range(start, WIDE - p.w + 1) for y in range(rows - p.h + 1)
                         if not used[y:y + p.h, x:x + p.w].any()), None)
            if spot is None:
                return False
            p.tx, p.ty = spot
            used[p.ty:p.ty + p.h, p.tx:p.tx + p.w] = True
        full = np.flatnonzero(used.mean(0) > .9)
        start = full[-1] + 1 if len(full) else start
    return True


def write_page(root, sets, rows):
    art, high = np.zeros((rows * T, WIDE * T), np.uint8), np.full((rows * T, WIDE * T), NONE)
    for p in (e for entries in sets.values() for e in entries if isinstance(e, Piece)):
        at = p.tx, p.ty, p.w, p.h
        tiles_at(art, *at)[:], tiles_at(high, *at)[:] = p.art, p.high
    color = np.dstack([land.PAL[art], np.where(art > 0, 255, 0).astype(np.uint8)])
    lift = np.zeros((*high.shape, 4), np.uint8)
    lift[..., 0], lift[..., 3] = np.maximum(high, 0), np.where(high == NONE, 0, 255)
    Image.fromarray(color, 'RGBA').save(f'{root}/assets/land.png', optimize=True)
    Image.fromarray(lift, 'RGBA').save(f'{root}/assets/land_elevation.png', optimize=True)


def piece_line(p):
    stands = ', .flat = true' if p.flat else '' if p.stands is None else f', .stands = {p.stands}'
    return (f'    pub const {p.name}: Piece = .{{ .tx = {p.tx}, .ty = {p.ty}, .w = {p.w}, '
            f'.h = {p.h}{stands} }};')


def swap_lines(head, swaps, tail, indent, per_row=4):
    """a swap list on one line, or in rows, their columns lined up as zig fmt has them"""
    items = [f'.{{ .{a}, .{b} }}' for a, b in swaps.items()]
    line = f'{head}&.{{ {", ".join(items)} }}{tail}' if len(items) > 1 else (
        f'{head}&.{{{items[0]}}}{tail}')
    if len(line) + indent <= 100:
        return [' ' * indent + line]
    wide = [max(map(len, items[k::per_row])) + 2 for k in range(min(per_row, len(items)))]
    rows = [items[k:k + per_row] for k in range(0, len(items), per_row)]
    rows = [''.join(f'{s},'.ljust(w) for s, w in zip(row, wide)).rstrip() for row in rows]
    return [f'{" " * indent}{head}&.{{', *(' ' * (indent + 4) + row for row in rows),
            f'{" " * indent}}}{tail}']


def paint_lines(paint, of, shared):
    head = f'pub const {paint.name}: Piece.Paint = .{{'
    tail = ', .outline = true };' if paint.outline else ' };'
    if paint.shared in shared:
        line = f'    {head} .of = {of}, .swaps = {paint.shared}{tail}'
        swaps = [f'        .swaps = {paint.shared},']
    else:
        line, *more = swap_lines(f'{head} .of = {of}, .swaps = ', paint.swaps, tail, 4)
        line = ' ' * 101 if more else line
        swaps = swap_lines('.swaps = ', paint.swaps, ',', 8)
    if len(line) <= 100:
        return [line]
    outline = ['        .outline = true,'] * paint.outline
    return [f'    {head}', f'        .of = {of},', *swaps, *outline, '    };']


def shared_swaps(entries):
    """the named swap lists that more than one paint has"""
    lists, uses = {}, {}
    for e in entries:
        if isinstance(e, Paint) and e.shared:
            assert lists.setdefault(e.shared, e.swaps) == e.swaps, (e.name, 'has its own swaps')
            uses[e.shared] = uses.get(e.shared, 0) + 1
    return {k: v for k, v in lists.items() if uses[k] > 1}


def write_table(root, sets):
    home = {e.name: s for s in reversed(sets) for e in sets[s] if isinstance(e, Piece)}
    lines = ['//! the pieces of the land page, a set each: where they lie on assets/land.png, and '
             'their paints', '', 'const Piece = @import("Piece.zig");']
    for name, entries in sets.items():
        lines += ['', f'pub const {name} = struct {{']
        own, shared = {e.name for e in entries}, shared_swaps(entries)
        for k, swaps in shared.items():
            lines += swap_lines(f'const {k}: []const Piece.Swap = ', swaps, ';', 4)
        lines += [''] * bool(shared)
        for e in entries:
            if isinstance(e, Piece):
                lines.append(piece_line(e))
            else:
                lines += paint_lines(e, e.of if e.of in own else f'{home[e.of]}.{e.of}', shared)
        lines.append('};')
    open(f'{root}/src/game/art/land/drawn.zig', 'w').write('\n'.join(lines) + '\n')


# the check: the three files read back, against the sets read by their own scripts

def read_table(root):
    """set -> name -> piece (tx, ty, w, h, stands, flat) or paint (set, piece, swaps, outline)"""
    out, now = {}, None
    text = open(f'{root}/src/game/art/land/drawn.zig').read()
    shared = dict(re.findall(r'\n    const (\w+): \[\]const Piece\.Swap = (.*?);', text, re.S))
    for m in re.finditer(r'pub const (\w+)(?: = struct|: Piece( = |\.Paint = )(.*?);)', text, re.S):
        name, kind, body = m.groups()
        if kind is None:
            now = out[name] = {}
        elif kind == ' = ':
            v = {k: int(n) for k, n in re.findall(r'\.(\w+) = (\d+)', body)}
            now[name] = v['tx'], v['ty'], v['w'], v['h'], v.get('stands'), '.flat = true' in body
        else:
            home, of = re.search(r'\.of = (?:(\w+)\.)?(\w+)', body).groups()
            named = re.search(r'\.swaps = (\w+)', body)
            swaps = re.findall(r'\{ \.(\w+), \.(\w+) \}', shared[named[1]] if named else body)
            now[name] = home or list(out)[-1], of, swaps, 'outline' in body
    return out


def painted(art, swaps, outline):
    out = art.copy()
    for a, b in swaps:
        out[art == NAMES.index(a)] = NAMES.index(b)
    if outline:
        p = np.pad(art, 1) == 0
        near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        out[(art == 1) & near] = 1
    return out


def boxed(name, piece, a, empty):
    """a reader's art, cut to the text's box, back on its tiles"""
    line = re.search(rf'\n{piece} \d+ \d+ (\d+) (\d+)(?: old)?(.*(?:\n     .*)*)', text_of(name))
    out = np.full((int(line[2]) * T, int(line[1]) * T), empty)
    box = re.search(r'  box (\d+) (\d+)', line[3])
    x, y = map(int, box.groups()) if box else (0, 0)
    out[y:y + a.shape[0], x:x + a.shape[1]] = a
    return out


def known(red):
    return np.where(red > 0, red.astype(int), NONE)


def from_land(name, land_set):
    """land.py's reader; cherry is read by it too, on top of the land's pieces"""
    if name == 'land':
        s = land_set
    else:
        s = land.Set.__new__(land.Set)
        s.p, s.height, s.shift = dict(land_set.p), {}, None
        s.grounds, s.trees, s.great = {}, {}, []
        s.art = np.array(Image.open(f'{HERE}{name}.png'))
        s.high = np.array(Image.open(f'{HERE}{name}_height.png'))[..., 0]
        for line in text_of(name).replace('\n     ', '  ').split('\n'):
            if line and line[0] != ' ':
                s.read(line)
    of = dict(re.findall(r'\n(\w+)  of (\w+)', text_of(name)))
    out = {}
    for n in re.findall(r'\n(\w+) \d+ \d+ \d+ \d+(?= |\n)', text_of(name)):
        high = s.height.get(n, np.zeros(s.p[n].shape))
        out[n] = boxed(name, n, s.p[n], 0), boxed(name, n, known(high), NONE)
    for n, base in of.items():
        while base in of:
            base = of[base]
        home = name if base in out else 'land'
        out[n] = boxed(home, base, s.p[n], 0), None
    if name == 'land':
        for crown, look in ((c, k) for c, looks in RAMPED.items() for k in looks):
            art = land.swapped(s.p[crown], land.ramp_swap('own', look))
            out[f'{crown}_{look}'] = boxed(name, crown, art, 0), None
    return out


def from_iron(name):
    """iron.py's reader, which weight.py and ends.py use too"""
    import ends
    import iron
    iron.SET = name
    kit = iron.Kit()
    out = {n: (a, known(kit.z[n]) if n in kit.z else np.full(a.shape, NONE))
           for n, a in kit.a.items()}
    text = re.sub(r'\n {5}(?=\S)', '  ', text_of(name))
    for n in kit.z:
        listed = re.search(rf'\n{n} \d.*', text)[0]
        swaps = re.findall(r'  swap (\S+(?: \S+)*)', listed)
        for look, swap in zip(PAINTS.get(n, []), swaps, strict=True):
            out[f'{n}_{look}'] = kit.art(n, swap), None
    if name == 'ends':
        ends.paints(kit)
        out |= {f'{n}_{look}': (kit.art(n, swap), None)
                for n, looks in kit.paint.items() for look, swap in looks.items()}
    if name == 'iron':
        art, high = np.zeros((224, 128), np.uint8), np.full((224, 128), NONE)
        iron.lay_tower(art, kit, 16 - 9, 0)
        for n, (x, y) in kit.lays['tower'].items():
            h, w = kit.z[n].shape
            high[y * T:y * T + h, (x + 1) * T:(x + 1) * T + w] = known(kit.z[n])
            del out[n]
        out['tower'] = art, high
    return out


def from_rock(_):
    import rock
    cells, out = rock.load(), {}
    for n in {k[0] for k in cells}:
        w, h = (max(k[i] for k in cells if k[0] == n) + 1 for i in (1, 2))
        art, high = (np.block([[cells[n, i, j][q] if q == 0 else
                                np.where(cells[n, i, j][1][..., 3] > 0,
                                         cells[n, i, j][1][..., 0].astype(int), NONE)
                                for i in range(w)] for j in range(h)]) for q in (0, 1))
        out[n] = art, high
    return out


def from_falls(_):
    import falls
    return {n: (art, np.where(high > 0, high, NONE)) for n, (art, high) in falls.load().items()}


def from_rim(_):
    import rim
    return {n: (art, np.where(high, 0, NONE)) for n, (art, high) in rim.load().items()}


def from_flat(name):
    """water, air_water: they have no heights"""
    of_set = importlib.import_module(name).load()
    return {n: (art, np.full(art.shape, NONE)) for n, art in of_set.items()}


def from_bridge(_):
    """laid by the class that lays the accepted pictures, on an empty ground"""
    import bridge
    pieces, builds = bridge.load()
    out = {}

    def laid(q, words=(), look=''):
        ground = bridge.Land(np.zeros(q['im'].shape, np.uint8))
        ground.piece(q, 0, 0, words, look)
        return ground.im, np.where(ground.z > 0, ground.z, NONE).astype(int)
    for n, q in pieces.items():
        out[n] = laid(q)
        for look in q['looks']:
            kind, _, side = look.partition('_')
            if side == 'far':
                for near in ('left', 'right'):
                    out[f'{n}_{kind}_{near}_far'] = laid(q, (near, 'far'), kind)
            else:
                out[f'{n}_{look}'] = laid(q, (side,), kind)
    return out


def role(name, piece, stands, flat):
    """stands and flat are the text's; the piece's name if its text says neither, nor hangs"""
    line = lay_first(name, piece) if piece in WHOLE.get(name, []) else piece
    words = re.search(rf'(?m)^{line} \d+ \d+ \d+ \d+(.*(?:\n     .*)*)', text_of(name))[1]
    at = re.search(r'\bstands\b ?(\d*)', words)
    assert flat == bool(re.search(r'\bflat\b', words)), (name, piece, 'flat')
    assert (stands is None) == (at is None), (name, piece, 'stands')
    assert not at or not at[1] or stands == int(at[1]), (name, piece, stands)
    return [] if at or flat or 'hangs' in words else [f'{name}.{piece}']


def lay_first(name, thing):
    places = lay_places(name, thing)
    return min(places, key=lambda n: places[n][1])


def differ(a, b, empty):
    """px that differ, the smaller one filled up with empty ones"""
    h, w = (max(a.shape[k], b.shape[k]) for k in (0, 1))
    a, b = (np.pad(q, ((0, h - q.shape[0]), (0, w - q.shape[1])), constant_values=empty)
            for q in (a, b))
    return int((a != b).sum())


def check(root):
    table = read_table(root)
    rgba = np.array(Image.open(f'{root}/assets/land.png'))
    lift = np.array(Image.open(f'{root}/assets/land_elevation.png'))
    page = land.indexed(f'{root}/assets/land.png')
    high = np.where(lift[..., 3] > 0, lift[..., 0].astype(int), NONE)
    assert page.max() < 16 and not rgba[rgba[..., 3] == 0].any(), 'a colour outside the 16'
    assert set(np.unique(rgba[..., 3])) == {0, 255} and not lift[..., 1:3].any()
    taken, land_set = np.zeros((page.shape[0] // T, WIDE), int), land.Set()
    wrong, count = dict(colour=0, height=0, painted=0), dict(pieces=0, flat=0, paints=0)
    loose = []
    for name, entries in table.items():
        want = (from_land(name, land_set) if name in ('land', 'cherry') else
                dict(rock=from_rock, bridge=from_bridge, rim=from_rim, falls=from_falls,
                     water=from_flat, air_water=from_flat)
                .get(name, from_iron)(name))
        old = set(re.findall(r'\n(\w+) \d+ \d+ \d+ \d+ old', text_of(name))) - set(KEPT_OLD)
        assert set(want) - old == set(entries), (name, set(want) - old ^ set(entries))
        for n, entry in entries.items():
            if len(entry) == 6:
                *at, stands, flat = entry
                loose += role(name, n, stands, flat)
                count['flat'] += flat
                taken[at[1]:at[1] + at[3], at[0]:at[0] + at[2]] += 1
                off = [differ(tiles_at(page, *at), want[n][0], 0),
                       differ(tiles_at(high, *at), want[n][1], NONE)]
                wrong['colour'] += off[0]
                wrong['height'] += off[1]
                count['pieces'] += 1
            else:
                home, of, swaps, outline = entry
                art = painted(tiles_at(page, *table[home][of][:4]), swaps, outline)
                off = [differ(art, want[n][0], 0)]
                wrong['painted'] += off[0]
                count['paints'] += 1
            if any(off):
                print('differs:', name, n, *off, 'px')
    lone = np.kron(taken == 0, np.ones((T, T), bool))
    assert taken.max() == 1, 'two pieces share a tile'
    assert not page[lone].any() and (high[lone] == NONE).all(), 'px outside every piece'
    tiles = sum(tiles_at(page, x, y).any() for y, x in np.argwhere(taken))
    print(f'{count["pieces"]} pieces, {count["flat"]} of them flat, {count["paints"]} paints')
    print(f'{tiles} tiles drawn in {taken.sum()} taken, {taken.shape[0]} rows, '
          f'{np.flatnonzero(taken.any(0))[-1] + 1} columns')
    print('neither flat, stands nor hangs in the text:', *loose)
    print('px that differ:', *(f'{k} {v}' for k, v in wrong.items()))
    return sum(wrong.values())


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    loaded = {name: load_set(name) for name in SETS}
    write_page(sys.argv[1], loaded, place(loaded))
    write_table(sys.argv[1], loaded)
    sys.exit(check(sys.argv[1]) > 0)
