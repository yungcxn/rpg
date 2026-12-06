# the cyborg dash's afterimages as picked (page 2026-12-05 cyborg-levels-3 dash, the user "cyborg
# dash is okay"): the dash's lean (frame 2 of 4) per facing as a one color silhouette, the ink
# outline kept, thinned by the page's 4x4 bayer dither. Variants newest to oldest: sky, blue,
# purple, navy; keep 1, .78, .67, .56. Run after every rasterize of agent/art/cyborg/sheet.txt:
# python3 -I agent/art/cyborg/afterimages.py (from the repo root). Writes rows 29..31, tx 0..35
# of the sheet, normals and elevation (variant v, facing f: tx (v * 3 + f) * 3; see
# src/game/art/cyborg.zig afterimage)
import re
from PIL import Image

TILE = 16
SRC_ROW, DST_ROW, CELL = 26, 29, 3
DASH_TX = [16, 48, 80]
LEAN = 2
VARIANTS = [(13, 1.0), (11, 0.78), (10, 0.67), (3, 0.56)]
INK = 1
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

text = open("src/game/palette.zig").read()
table = text[text.index("pub const rgb"):]
rgb = [int(h, 16) for h in re.findall(r"0x([0-9a-f]{6})", table)[:16]]


def color(i):
    return ((rgb[i] >> 16) & 255, (rgb[i] >> 8) & 255, rgb[i] & 255, 255)


ink = color(INK)[:3]
images = {n: Image.open(f"assets/{n}.png").convert("RGBA") for n in ("sheet", "normals", "elevation")}
side = CELL * TILE
for v, (tint, keep) in enumerate(VARIANTS):
    for f, dash_tx in enumerate(DASH_TX):
        sx = (dash_tx + LEAN * CELL) * TILE
        sy = SRC_ROW * TILE
        dx = (v * 3 + f) * CELL * TILE
        dy = DST_ROW * TILE
        sheet = images["sheet"]
        src = sheet.crop((sx, sy, sx + side, sy + side))
        out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        mask = Image.new("L", (side, side), 0)
        for y in range(side):
            for x in range(side):
                p = src.getpixel((x, y))
                if p[3] == 0 or BAYER[y % 4][x % 4] >= keep * 16:
                    continue
                out.putpixel((x, y), p if p[:3] == ink else color(tint))
                mask.putpixel((x, y), 255)
        sheet.paste(out, (dx, dy))
        for name in ("normals", "elevation"):
            im = images[name]
            part = Image.new("RGBA", (side, side), (0, 0, 0, 0))
            part.paste(im.crop((sx, sy, sx + side, sy + side)), (0, 0), mask)
            im.paste(part, (dx, dy))
for name, im in images.items():
    im.save(f"assets/{name}.png")
