# glyph.py: the 16 colours as one letter each, and the strips' cell. shared by parts.py, cut.py, align.py
import os, re
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(D)))
G = '.kwnrugolspbiyeW'  # . clear, k ink, w wine, n navy, r red, u rust, g green, o orange, l lime, s sand,
#                         p purple, b blue, i pink, y sky, e peach, W snow
_hx = re.findall(r'0x[0-9a-f]{6}', open(f'{ROOT}/src/game/art/base/palette.zig').read().split('pub const rgb')[1])[:16]
RGB = {g: tuple(int(h[i:i + 2], 16) for i in (2, 4, 6)) for g, h in zip(G, _hx)}
BACK = {v: k for k, v in RGB.items() if k != '.'}
W, H = 64, 48
def save(cells, artist, name):
    """cells: a grid (48 rows of 64 letters) a frame -> <artist>/raw/<name>.png (clear) and <artist>/<name>.png
    (on grass with the game's foot shadow, one shadow for all frames)"""
    os.makedirs(f'{D}/{artist}/raw', exist_ok=True)
    raw = Image.new('RGBA', (W * len(cells), H))
    for i, g in enumerate(cells):
        for y, r in enumerate(g):
            for x, c in enumerate(r):
                if c != '.': raw.putpixel((i * W + x, y), RGB[c] + (255,))
    raw.save(f'{D}/{artist}/raw/{name}.png'); on_grass(raw).save(f'{D}/{artist}/{name}.png')
def on_grass(raw):
    n = raw.width // W; a = raw.getchannel('A')
    feet = [x for i in range(n) for x in range(W) for y in range(H - 5, H) if a.getpixel((i * W + x, y))]
    lo, hi = (min(feet) - 1, max(feet) + 1) if feet else (26, 38)
    grass = Image.open(f'{D}/grass.png').convert('RGBA'); out = Image.new('RGBA', raw.size)
    for i in range(n):
        c = grass.copy()
        for y, inset in ((H - 2, 0), (H - 1, 3)):
            for x in range(max(0, lo + inset), min(W, hi - inset + 1)):
                if (x + y) % 2: c.putpixel((x, y), RGB['n'] + (255,))
        out.paste(c, (i * W, 0))
    out.alpha_composite(raw); return out.convert('RGB')
def load(artist, name):
    im = Image.open(f'{D}/{artist}/raw/{name}.png').convert('RGBA')
    return [[''.join('.' if im.getpixel((i * W + x, y))[3] == 0 else BACK.get(im.getpixel((i * W + x, y))[:3], '?')
                     for x in range(W)) for y in range(H)] for i in range(im.width // W)]
