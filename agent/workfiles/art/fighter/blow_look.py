# blow_look.py: cells and sheets: px on the game's grass, rows at 1x with 5x below, each cell's box kept in BOX
from blow_still import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/blow'; INV = {c: q[:3] for q, c in stage.BACK.items()}; BOX = []
def cell(name, w, h, *what, at=None, bare=False):   # px dicts or (px, x, y), root at at; bare: plain grass without the game's hatch
    sc = Stage(min(208, max(176, w + 12)), 100).sc; sc.frame(); im = Image.new('RGB', (w, h), INV['l']) if bare else sc.ground.crop((8, 10, 8 + w, 10 + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    for q in what:
        px, x, y = q if isinstance(q, tuple) else (q, 0, 0)
        for (a, b), c in px.items():
            if 0 <= round(X + a + x) < w and 0 <= round(Y + b + y) < h: im.putpixel((round(X + a + x), round(Y + b + y)), INV[c])
    im.name = name; return im
def black(name, px, w=44, h=40, at=None): return cell(name, w, h, {p: 'k' for p in px}, at=at)
def sheet(rows, name, k=5, small=True):
    W = max(sum(i.width + 1 for i in r) for r in rows) * k; H = sum(max(i.height for i in r) * (k + small) + 12 for r in rows); o = Image.new('RGB', (W, H), (40, 40, 48)); y = 0; BOX.clear()
    for r in rows:
        h = max(i.height for i in r); x = 0
        for i in r:
            if small: o.paste(i, (x, y))
            Y = y + (h + 3) * small; o.paste(i.resize((i.width * k, i.height * k), 0), (x * k, Y)); BOX.append((getattr(i, 'name', '?'), x * k, Y, (x + i.width) * k, Y + i.height * k)); x += i.width + 1
        y += h * (k + small) + 12
    o.save(f'{OUT}/{name}.png'); return o
