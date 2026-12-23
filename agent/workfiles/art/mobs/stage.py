# stage.py: a mob's move as a little scene in game pixels: the real player, grass, trees, your drawn cells.
# in <mob>/scene.py (run from anywhere):
#   import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
#   from stage import *
#   M = cells(__file__)                    reads every cells*.txt beside the script (format below)
#   s = Scene(176, 96, night=False)        a clip; a frame is 2 game ticks (33 ms): 176x96 px at most 224x126
#   for f in range(90):
#       s.frame()
#       s.put(M['idle1'], x, y)            x the cell's anchor, y its feet row; drawn by y, back to front
#       s.put(player('walk', 'right', f // 4), 40, 60, lift=0)   lift: px above the ground (shadow stays)
#   s.save(__file__, 'special')            -> <mob>/special.png (a strip, all frames in a row) and special_look.png
# put(cell, x, y, lift=0, flip=False, shadow=True, z=0): z moves it in the drawing order only
#   s.flat(cell, x, y)  lies on the ground, under everything (blood, prints, bodies' pools), no shadow
#   s.over(cell, x, y)  above everything (hearts of the bar, a flash); x, y its anchor and feet as in put
#   s.line(x0, y0, x1, y1, 'k')  a one px line in a letter's colour, drawn with the figures at y=max(y0,y1)
# player(act, dir, i): act idle 2 walk 6 run 6 swing 4 chop 4 thrust 4 hurt 1 flash 1 roll 9 lift 2 carry 6 throw 2
#   dir down up left right; i wraps. slash(dir, i): the blade's crescent for swing frames 1 2 3 (put it at the
#   player's x, y with z=1). prop(name): tree dark pine birch bush stump log pot rock tall (tall grass, lies flat)
#   flower sunflower lantern. heart(kind): full half empty cracked. mob(name, i, left=False): the built grazer (herd
#   beast), collie, crab, walking to the right, for a second body. pond(x0, y0, x1, y1): water in the ground, before frames
# cells*.txt:
#   cell <name> [at <ax> <ay>] [like <other>] [noink] [glow]
#   <rows of letters>   . clear, k ink, w wine, n navy, r red, u rust, g green, o orange, l lime, s sand,
#                       p purple, b blue, i pink, y sky, e peach, W snow
#   at: the anchor column and the feet row inside the rows (default: middle, last row). ink is laid round the
#   figure by itself (not with noink); a cell with "like" and no rows is a copy; glow: keeps its colours by night
import glob, math, os, re, sys
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))))
G = '.kwnrugolspbiyeW'
_hx = re.findall(r'0x[0-9a-f]{6}', open(f'{ROOT}/src/game/art/base/palette.zig').read().split('pub const rgb')[1])[:16]
RGB = {g: tuple(int(h[i:i + 2], 16) for i in (2, 4, 6)) for g, h in zip(G, _hx)}
BACK = {v: k for k, v in RGB.items() if k != '.'}
NIGHT = dict(zip(G, '.kknwwnugonnpbuy'))  # one step darker, never off the 16
SHEET = Image.open(f'{ROOT}/assets/sheet.png').convert('RGBA')
class Cell:
    def __init__(s, px, glow=False): s.px, s.glow = px, glow      # px: {(dx, dy): letter}, 0,0 the feet anchor
    def recolour(s, table): return Cell({p: table.get(c, c) for p, c in s.px.items()}, s.glow)
    def flat(s, letter='k'): return Cell({p: letter for p in s.px}, s.glow)
    def flip(s): return Cell({(-x, y): c for (x, y), c in s.px.items()}, s.glow)
def ink(px):
    out = dict(px)
    for (x, y), c in px.items():
        if c != 'k':
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): out.setdefault(q, 'k')
    return out
def cells(script):
    out = {}
    for path in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(script)), 'cells*.txt'))):
        name, rows, opt = None, [], {}
        def close():
            if name is None: return
            if not rows and 'like' in opt: out[name] = out[opt['like']]; return
            w = max(map(len, rows)); ax, ay = opt.get('at', (w // 2, len(rows) - 1)); px = {}
            for y, r in enumerate(rows):
                for x, c in enumerate(r):
                    if c in '. ': continue
                    if c not in RGB: sys.exit(f'{path}: cell {name}: letter {c!r}')
                    px[x - ax, y - ay] = c
            out[name] = Cell(px if 'noink' in opt else ink(px), 'glow' in opt)
        for l in open(path):
            l = l.split('#')[0].rstrip()
            if not l: continue
            w = l.split()
            if w[0] == 'cell' and len(w) > 1:
                close(); name, rows, opt, i = w[1], [], {}, 2
                while i < len(w):
                    if w[i] == 'at': opt['at'] = (int(w[i + 1]), int(w[i + 2])); i += 3
                    elif w[i] == 'like': opt['like'] = w[i + 1]; i += 2
                    else: opt[w[i]] = True; i += 1
            else: rows.append(l)
        close()
    return out
def cut(x, y, w, h, ax=None, ay=None):
    im = SHEET.crop((x, y, x + w, y + h)); p = im.load(); out = {}
    pts = {(i, j): BACK[p[i, j][:3]] for i in range(w) for j in range(h) if p[i, j][3] and p[i, j][:3] in BACK}
    if not pts: sys.exit(f'nothing on the sheet at {x},{y}')
    ax = w // 2 if ax is None else ax; ay = max(j for _, j in pts) if ay is None else ay
    return Cell({(i - ax, j - ay): c for (i, j), c in pts.items()})
D4 = ('down', 'up', 'right', 'left')
def _wide(tx, ty, n): return {d: (tx + 3 * n * k, ty, n, 3) for k, d in enumerate(D4)}
def _thin(tx, ty, n, step=None): return {d: (tx + (step or n) * k, ty, n, 1) for k, d in enumerate(D4)}
ACT = {'idle': _thin(57, 0, 2), 'walk': _thin(33, 0, 6), 'run': _wide(10, 11, 6), 'swing': _wide(0, 15, 4),
       'hurt': _thin(65, 0, 1), 'flash': _thin(69, 0, 1), 'carry': _thin(50, 15, 6, 10),
       'chop': {'down': (49, 4, 4, 1), 'up': (53, 4, 4, 1), 'right': (24, 17, 4, 3), 'left': (36, 17, 4, 3)},
       'thrust': {'down': (48, 17, 4, 3), 'up': (69, 4, 4, 1), 'right': (60, 17, 4, 3), 'left': (72, 17, 4, 3)},
       'lift': {'down': (48, 15, 2, 1), 'up': (58, 15, 2, 1), 'right': (104, 1, 2, 3), 'left': (116, 1, 2, 3)},
       'throw': {'down': (56, 15, 2, 1), 'up': (66, 15, 2, 1), 'right': (110, 1, 2, 3), 'left': (122, 1, 2, 3)},
       'roll': {'down': (9, 39, 9, 1), 'up': (0, 39, 9, 1), 'right': (18, 39, 9, 1), 'left': (18, 39, 9, 1)}}
def player(act, dir, i=0):
    tx, ty, n, w = ACT[act][dir]
    c = cut((tx + (i % n) * w) * 16, ty * 16, w * 16, 32, ay=31 if act in ('roll',) else None)
    return c.flip() if act == 'roll' and dir == 'left' else c
def _arc(dir, i):
    mid = {'right': 0, 'down': 90, 'left': 180, 'up': 270}[dir]; a0, a1 = [(-75, -10), (-70, 45), (0, 75)][(i - 1) % 3]
    out = {}
    for t in range(0, 101):
        a = math.radians(mid + a0 + (a1 - a0) * t / 100); thick = 1 + 4 * (t / 100)
        for q in range(int(thick * 2)):
            r = 19 - q / 2; out[round(math.cos(a) * r), round(math.sin(a) * r * 0.8) - 11] = 'W' if q < 3 else 'y'
    return Cell(ink(out), True)
slash = _arc
HEART = {'full': 0, 'half': 1, 'empty': 2, 'cracked': 3}
def heart(kind): return cut(16 * HEART[kind], 352, 16, 16)
PROP = {'tree': (64, 176, 32, 64), 'pine': (1472, 256, 32, 64), 'birch': (1504, 256, 32, 64), 'bush': (48, 176, 16, 16),
        'dark': (736, 864, 32, 48), 'stump': (1584, 256, 16, 16), 'log': (1600, 256, 32, 16), 'pot': (0, 880, 16, 16),
        'rock': (16, 880, 16, 16), 'tall': (0, 736, 16, 16), 'flower': (32, 736, 16, 16), 'sunflower': (0, 176, 16, 32),
        'lantern': (0, 752, 16, 16)}
def prop(name): return cut(*PROP[name])
MOB = {'grazer': (36, 29, 4, 3), 'collie': (32, 24, 4, 4), 'crab': (80, 86, 4, 4)}
def mob(name, i=0, left=False):
    tx, ty, n, w = MOB[name]; c = cut((tx + (i % n) * w) * 16, ty * 16, w * 16, 32)
    return c.flip() if left else c
class Scene:
    def __init__(s, w=176, h=96, night=False, seed=7):
        s.w, s.h, s.night, s.frames, s.now = w, h, night, [], None
        base = SHEET.crop((0, 0, 16, 16)).convert('RGB'); s.ground = Image.new('RGB', (w, h), RGB['l']); r = seed
        hatch = [SHEET.crop((32, 0, 48, 16)).convert('RGBA')]
        for y in range(0, h, 16):
            for x in range(0, w, 16):
                r = (r * 1103515245 + 12345) & 0x7fffffff
                if (r >> 16) % 3 == 0: s.ground.paste(hatch[0], (x, y), hatch[0])
        if night: s.ground = s._dark(s.ground)
    def pond(s, x0, y0, x1, y1):
        im = s.ground; w = SHEET.crop((160, 32, 176, 48)).convert('RGB')
        if s.night: w = s._dark(w)
        for y in range(y0, y1):
            for x in range(x0, x1):
                e = min(x - x0, x1 - 1 - x) + min(y - y0, y1 - 1 - y)
                if e >= 5 and 0 <= x < s.w and 0 <= y < s.h: im.putpixel((x, y), RGB['k'] if e == 5 else w.getpixel((x % 16, y % 16)))
    def _dark(s, im):
        im = im.copy(); p = im.load()
        for x in range(im.width):
            for y in range(im.height): p[x, y] = RGB[NIGHT[BACK.get(p[x, y], 'k')]]
        return im
    sky = 0                                     # px all is drawn lower: room over a tall one
    def frame(s): s._close(); s.now = {'flat': [], 'fig': [], 'over': []}
    def put(s, cell, x, y, lift=0, flip=False, shadow=True, z=0):
        s.now['fig'].append((y + z, len(s.now['fig']), cell.flip() if flip else cell, round(x), round(y), round(lift), shadow))
    def flat(s, cell, x, y): s.now['flat'].append((cell, round(x), round(y)))
    def over(s, cell, x, y): s.now['over'].append((cell, round(x), round(y)))
    def line(s, x0, y0, x1, y1, letter='k', glow=False):
        n = max(abs(round(x1 - x0)), abs(round(y1 - y0)), 1); y = max(y0, y1)
        px = {(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n - y)): letter for i in range(n + 1)}
        s.now['fig'].append((y, len(s.now['fig']), Cell(px, glow), 0, round(y), 0, False))
    def _draw(s, p, cell, x, y, lit=False):
        for (dx, dy), c in cell.px.items():
            q = (x + dx, y + dy + s.sky)
            if 0 <= q[0] < s.w and 0 <= q[1] < s.h: p[q] = RGB[NIGHT[c] if s.night and not (cell.glow or lit) else c]
    def _close(s):
        if s.now is None: return
        im = s.ground.copy(); p = im.load(); dark = RGB[NIGHT['g'] if s.night else 'g']
        for c, x, y in s.now['flat']: s._draw(p, c, x, y)
        for _, _, c, x, y, lift, shadow in s.now['fig']:
            if not shadow: continue
            low = [dx for (dx, dy) in c.px if dy > -6] or [0]; lo, hi = min(low), max(low)
            for dy, inset in ((-1, 1), (0, 0), (1, 1), (2, 3)):
                for dx in range(lo + inset, hi + 1 - inset):
                    if 0 <= x + dx < s.w and 0 <= y + dy + s.sky < s.h: p[x + dx, y + dy + s.sky] = dark
        for _, _, c, x, y, lift, _ in sorted(s.now['fig'], key=lambda t: t[:2]): s._draw(p, c, x, y - lift)
        for c, x, y in s.now['over']: s._draw(p, c, x, y, True)
        s.frames.append(im); s.now = None
    def save(s, script, name, look=6, every=None):
        s._close(); d = os.path.dirname(os.path.abspath(script)); n = len(s.frames)
        strip = Image.new('RGB', (s.w * n, s.h))
        for i, f in enumerate(s.frames): strip.paste(f, (i * s.w, 0))
        strip.save(f'{d}/{name}.png'); every = every or max(1, n // 12); pick = list(range(0, n, every))[:12]
        cols = 3; k = max(1, min(4, 1900 // (cols * s.w))); rows = -(-len(pick) // cols)
        o = Image.new('RGB', (cols * (s.w + 2), rows * (s.h + 2)), (255, 0, 255))
        for j, i in enumerate(pick): o.paste(s.frames[i], (j % cols * (s.w + 2), j // cols * (s.h + 2)))
        o.resize((o.width * k, o.height * k), 0).save(f'{d}/{name}_look.png')
        print(f'{name}: {n} frames of {s.w}x{s.h}; look: frames {pick} at {k}x')
