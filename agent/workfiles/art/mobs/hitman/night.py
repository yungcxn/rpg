# light by night for the hitman's clips: pools of day ground with a torn edge, figures dark, lit or in the flash
from stage import *
DARK = dict(NIGHT, b='b', r='r')            # the hitman's own night: his lit side and the hat band stay
LIT = Scene(224, 126).ground                 # the same ground by day
FLASH = {'k': 'k', 'n': 'b', 'b': 'y', 'w': 'u', 'u': 'o', 'e': 'W', 'r': 'o', 's': 'W', 'p': 'y', 'y': 'W', 'o': 's', 'W': 'W'}
def day(c): return Cell(c.px, True)
def dark(c, table=DARK): return c if c.glow else Cell(c.recolour(table).px, True)
def flashed(c): return Cell(c.recolour(FLASH).px, True)
def join(*parts):
    px = {}
    for c, dx, dy in parts:
        for (x, y), l in c.px.items(): px[x + dx, y + dy] = l
    return Cell(px)
def over(*parts):                            # inked parts laid over each other: a later part's ink never cuts an earlier one
    px = {}
    for c, dx, dy in parts:
        for (x, y), l in c.px.items():
            q = (x + dx, y + dy)
            if l != 'k' or px.get(q) is None: px[q] = l
            elif inside(c, x, y): px[q] = l
    return Cell(px)
def inside(c, x, y): return all((x + i, y + j) in c.px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
def breathe(c, row):                         # everything above the row sinks one px, the row goes
    return Cell({(x, y + 1 if y < row else y): l for (x, y), l in c.px.items() if y != row}, c.glow)
HERO = dict(NIGHT, r='r')                    # the player by night: his cape stays red, he is never lost
def pool(cx, cy, rx, ry, v=0):               # a lamp's pool: wider than high, flat below, its rim torn into tufts of grass
    out = {}; on = set(); rx, ry = round(rx), round(ry)
    if rx < 3: return Cell(out, True)
    x0, y0 = round(cx) // 2 * 2, round(cy) // 2 * 2; low = ry * .72; q6 = 6 if rx > 20 else 4
    for y in range(y0 - ry * 3 // 2 // 2 * 2, y0 + ry + 4, 2):
        for x in range(x0 - rx * 3 // 2 // 2 * 2, x0 + rx * 3 // 2, 2):
            dx, dy = (x + 1 - cx) / rx, (y + 1 - cy) / (ry if y + 1 < cy else low); a = math.atan2(dy, dx)
            tuft = ((x // q6 * 73 + y // 2 * 151 + x // q6 * (y // 2) * 37) % 101) / 101 - .5
            fine = ((x // 2 * 57 + y // 2 * 113 + v % 2 * 29) % 97) / 97 - .5
            d = abs(dx) ** 2.2 + abs(dy) ** 2.2 + tuft * (.5 if rx > 20 else .8) + fine * .12 + .07 * math.sin(3 * a + 1) + .05 * math.sin(7 * a)
            if d < 1: on.add((x, y))
    for x, y in on:
        if sum(q in on for q in ((x + 2, y), (x - 2, y), (x, y + 2), (x, y - 2))) < 2: continue
        for q in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)):
            if 0 <= q[0] < 224 and 0 <= q[1] < 126: out[q] = BACK[LIT.getpixel(q)]
    return Cell(out, True)
