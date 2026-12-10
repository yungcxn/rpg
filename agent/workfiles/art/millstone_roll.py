# Boulderhead's Millstone roll: the millstone let off the mast rolling on its rope, into
# assets/sheet.png at tiles 199,6 (6 x 1): four face on frames (it rolls across the screen, its
# furrows turning), two edge on (it rolls up or down, the rivets on its rim running); the png
# is the source after this: rerun only to start over
import math
import sys
from PIL import Image

PAL = {'ink': (10, 8, 13), 'navy': (55, 52, 97), 'blue': (72, 84, 168), 'sky': (113, 153, 217),
       'snow': (223, 233, 245), 'rust': (158, 82, 82), 'orange': (242, 130, 92)}
TX, TY = 199, 6
R = 6.6


def face(turn):
    g = {}
    cx, cy = 7.5, 8.0
    for y in range(16):
        for x in range(16):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d >= R:
                continue
            ang = math.atan2(dy, dx) + turn
            if d > R - 1.1:
                g[(x, y)] = 'snow' if (ang * 8 / math.pi) % 2 < 0.4 else 'navy'
            elif d < 1.3:
                g[(x, y)] = 'ink'
            elif d < 2.1:
                g[(x, y)] = 'orange' if dy < 0 else 'rust'
            elif (ang * 6 / (2 * math.pi) + d * 0.09) % 1 < 0.22 and d > 2.3:
                g[(x, y)] = 'blue'
            else:
                g[(x, y)] = 'sky' if (dy + dx * 0.5) / R > 0.35 else 'snow'
    return outline(g)


def edge(shift):
    g = {}
    for y in range(2, 15):
        for x in range(5, 11):
            if x in (5, 10):
                g[(x, y)] = 'navy'
            elif (y + shift) % 4 == 0 and x in (6, 9):
                g[(x, y)] = 'snow'
            else:
                g[(x, y)] = 'sky' if x >= 8 else 'snow'
    g[(7, 8)] = 'ink'
    g[(8, 8)] = 'rust'
    return outline(g)


def outline(g):
    out = dict(g)
    for (x, y) in g:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in g and 0 <= q[0] < 16 and 0 <= q[1] < 16:
                out[q] = 'ink'
    return out


def main(path):
    im = Image.open(path).convert('RGBA')
    cells = [face(k * math.pi / 8) for k in range(4)] + [edge(0), edge(2)]
    for i, c in enumerate(cells):
        for (x, y), col in c.items():
            im.putpixel(((TX + i) * 16 + x, TY * 16 + y), PAL[col] + (255,))
    im.save(path)


main(sys.argv[1])
