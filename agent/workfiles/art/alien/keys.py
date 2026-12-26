# keys.py: the strip under a clip of the review page: which button is down, how long, where the stick points, one line of what happens.
# a scene calls tap, press, stage, let, stick, say as it plays; build.py lays the strip under its frames (176x100 becomes 176x122)
from PIL import Image
RGB = dict(k=(10, 10, 14)); LOG = []; NOW = [lambda: 0]; H = 22
GLYPH = {c: r.split('/') for c, r in (q.split('=') for q in '''A=.#./#.#/###/#.#/#.# B=##./#.#/##./#.#/##. C=.##/#../#../#../.## D=##./#.#/#.#/#.#/##. E=###/#../##./#../### F=###/#../##./#../#..
G=.##/#../#.#/#.#/.## H=#.#/#.#/###/#.#/#.# I=#/#/#/#/# J=..#/..#/..#/#.#/.#. K=#.#/#.#/##./#.#/#.# L=#../#../#../#../### M=#...#/##.##/#.#.#/#...#/#...# N=#..#/##.#/#.##/#..#/#..#
O=###/#.#/#.#/#.#/### P=###/#.#/###/#../#.. Q=###/#.#/#.#/###/..# R=##./#.#/##./#.#/#.# S=###/#../###/..#/### T=###/.#./.#./.#./.#. U=#.#/#.#/#.#/#.#/### V=#.#/#.#/#.#/#.#/.#.
W=#...#/#...#/#.#.#/##.##/#...# X=#.#/#.#/.#./#.#/#.# Y=#.#/#.#/.#./.#./.#. Z=###/..#/.#./#../### 0=###/#.#/#.#/#.#/### 1=.#/##/.#/.#/.# 2=###/..#/###/#../### 3=###/..#/.##/..#/###
4=#.#/#.#/###/..#/..# 5=###/#../###/..#/### 6=###/#../###/#.#/### 7=###/..#/..#/..#/..# 8=###/#.#/###/#.#/### 9=###/#.#/###/..#/### .=././././# ,=../../../.#/#. :=./#/./#/. -=.../.../###/.../... '=#/#/./././ '''.replace('\n', ' ').split())}
GLYPH["'"] = ['#', '#', '.', '.', '.']
def width(text): return sum(3 if c == ' ' else len(GLYPH[c][0]) + 1 for c in text.upper()) - 1
def write(im, x, y, text, rgb):
    for c in text.upper():
        if c == ' ': x += 3; continue
        [im.putpixel((x + i, y + j), rgb) for j, r in enumerate(GLYPH[c]) for i, v in enumerate(r) if v == '#']; x += len(GLYPH[c][0]) + 1
    return x
def _log(*e): LOG.append((NOW[0](), *e))
def tap(key): _log('tap', key)                      # 'light', 'heavy' or 'dodge': pressed and let go, lit for 6 frames; dodge has its key only in a clip that taps it
def press(key, stages=0): _log('press', key, stages)       # held from here; stages: how many this level has, shown as empty pips
def stage(n): _log('stage', n)                      # the held button has reached stage n
def let(key): _log('let', key)
def stick(x=0, y=0): _log('stick', x, y)            # -1, 0, 1 each, y down; stays until the next call
def meter(v): _log('meter', v)                       # his stamina, 0 to 1; None takes the bar away
def say(text=''): assert width(text) <= 172, f'{text}: {width(text)} px of 172'; _log('say', text)      # stays until the next one
def under(frames, pal):
    leaps = any(e[1:] == ('tap', 'dodge') for e in LOG)
    if all(e[1:] == ('tap', 'dodge') for e in LOG): return frames
    ink_, dark, mid, lit, red, white = (pal[c] for c in 'knbsrW'); out = []; log = sorted(LOG, key=lambda e: e[0]); i = 0
    down = {}; tapped = {}; count = {}; off = 0; got = 0; at = (0, 0); line = ''; left = None
    for f, im in enumerate(frames):
        while i < len(log) and log[i][0] <= f:
            _, what, *a = log[i]; i += 1
            if what == 'tap': tapped[a[0]] = f + 6
            elif what == 'press': down[a[0]] = True; count = {a[0]: a[1]}; got = 0
            elif what == 'stage': got = a[0]
            elif what == 'let': down.pop(a[0], None); tapped.pop(a[0], None); off = f + 20
            elif what == 'stick': at = tuple(a)
            elif what == 'meter': left = a[0]
            else: line = a[0]
        if count and not down and f >= off: count = {}      # the deed is over
        o = Image.new('RGB', (im.width, im.height + H), ink_); o.paste(im, (0, 0)); y = im.height + 2; x = 2
        for key, tone in (('light', lit), ('heavy', red)):
            on = key in down or tapped.get(key, -1) > f; w = width(key) + 6; o.paste(tone if on else dark, (x, y, x + w, y + 9)); o.paste(ink_, (x + 1, y + 1, x + w - 1, y + 8)) if not on else None
            write(o, x + 3, y + 2, key, ink_ if on else mid); x += w + 2
            for q in range(count.get(key, 0)): o.paste(mid, (x, y + 1, x + 5, y + 8)); o.paste(tone if q < got else ink_, (x + 1, y + 2, x + 4, y + 7)); x += 6
            if key in down: write(o, x + 1, y + 2, 'held', tone); 
            x += 21
        if leaps: on = tapped.get('dodge', -1) > f; o.paste(white if on else dark, (134, y, 159, y + 9)); on or o.paste(ink_, (135, y + 1, 158, y + 8)); write(o, 137, y + 2, 'dodge', ink_ if on else mid)
        if left is not None: write(o, 99, y + 2, 'stamina', mid); o.paste(dark, (128, y + 1, 160, y + 8)); o.paste(ink_, (129, y + 2, 159, y + 7)); o.paste(pal['l'], (129, y + 2, 129 + round(30 * left), y + 7)) if left > .02 else None
        for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1)): o.paste(white if (a and a == at[0]) or (b and b == at[1]) else dark, (166 + a * 3, y + 3 + b * 3, 169 + a * 3, y + 6 + b * 3))
        write(o, 3, y + 13, line, white); out.append(o)
    return out
