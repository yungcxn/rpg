# the porcupine out of polygons; writes cells.txt. feet row -1, facing right
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
SKIN = ('w', 'u', 'o')
def quill(f, x, y, deg, L, w=1.7, edge=True):           # dark at the root, a pale point
    a = math.radians(deg); c, s = math.cos(a), -math.sin(a); nx, ny = -s, c
    b = poly((x + nx * w, y + ny * w), (x + c * L, y + s * L), (x - nx * w, y - ny * w)) | {(math.floor(x + c * t / 2), math.floor(y + s * t / 2)) for t in range(0, int(L * 2) + 1)}
    f.part(b, 'n', edge)
    for q in b:
        t = ((q[0] + .5 - x) * c + (q[1] + .5 - y) * s) / L; f.px[q] = 'n' if t < .38 else 'y' if t < .62 else 'W'
def leg(f, x, y, far=False): f.solid(poly((x - 2, y - 4), (x + 2, y - 4), (x + 3, y), (x - 2, y)), *(('w', 'w', 'w') if far else SKIN), d=1, up=1)
def face(f, x, y):
    f.solid(poly((x - 6, y - 5), (x, y - 5), (x + 4, y - 3), (x + 7, y - 1), (x + 7, y + 3), (x + 2, y + 4), (x - 5, y + 4)), *SKIN, d=1, up=1)
    f.part({(x + 5, y - 1), (x + 6, y), (x + 6, y - 1), (x + 5, y)}, 'k', False); f.dots('s', (x + 1, y - 2)); f.dots('k', (x + 1, y - 3), (x + 2, y - 2), (x, y - 3))
def side(k):
    f = Fig(); b = k
    leg(f, -5 + k * 3, -1, True); leg(f, 7 - k * 3, -1, True); f.solid(tube((-6, -7 - b, 4), (2, -8 - b, 5), (8, -7 - b, 4)), *SKIN, d=2, up=1)
    leg(f, -8 - k, -1 - k); leg(f, 4 + k * 2, -1)
    for x, y, d, L in ((-9, -6, 184, 9), (-8, -8, 170, 12), (-6, -9, 156, 13), (-4, -10, 144, 14), (-1, -11, 134, 14), (2, -11, 124, 14), (5, -11, 114, 13), (8, -10, 104, 11)): quill(f, x, y - b, d + (4 if k else 0), L)
    for x, y, d, L in ((-6, -5, 172, 8), (-2, -7, 160, 9), (2, -8, 150, 10), (6, -8, 138, 10)): quill(f, x, y - b, d + (4 if k else 0), L)
    face(f, 11, -6 - b); return f.cell()
def ball(out):                                          # rolled up, every quill laid round; out: they stand and go
    f = Fig(); y = -11 if out else -9; f.part(tube((0, y, 7.6), (0, y + .4, 7.6), smooth=False), 'n')
    for R, l, m, off in ((6, 12, 14, 0), (2.4, 9, 9, .5)) if out else ((7, 6, 15, 0), (4.4, 6, 11, .5), (1.6, 5.6, 6, .2)):
        for i in sorted(range(m), key=lambda i: -math.sin(2 * math.pi * (i + off) / m)):
            a = 2 * math.pi * (i + off) / m; d = math.degrees(a) + (0 if out else 58)
            if y - math.sin(a) * R - math.sin(math.radians(d)) * l > -1.4: continue
            quill(f, math.cos(a) * R, y - math.sin(a) * R, d, l, 2)
    return f.cell()
def front():
    f = Fig()
    for x, y, d, L in ((-6, -8, 172, 10), (6, -8, 8, 10), (-6, -10, 156, 12), (6, -10, 24, 12), (-5, -12, 138, 13), (5, -12, 42, 13), (-3, -13, 120, 14), (3, -13, 60, 14), (-1, -14, 104, 14), (2, -14, 80, 14)): quill(f, x, y, d, L)
    for g in (-1, 1): f.solid(poly((g * 6 - 3, -5), (g * 6 + 2, -5), (g * 6 + 2, 0), (g * 6 - 3, 0)), *SKIN, d=1, up=1)
    for x, y, d, L in ((-6, -7, 164, 8), (5, -7, 16, 8), (-5, -9, 142, 9), (4, -9, 38, 9), (-2, -10, 116, 10), (2, -10, 64, 10)): quill(f, x, y, d, L)
    f.solid(poly((-5, -11), (4, -11), (6, -8), (3, -3), (2, -1), (-3, -1), (-4, -3), (-7, -8)), *SKIN, d=1, up=1)
    f.part({(x, y) for x in (-2, -1, 0, 1) for y in (-4, -3)}, 'k', False); f.dots('s', (-5, -8), (-4, -8), (3, -8), (4, -8)); f.dots('k', (-5, -9), (-4, -9), (-3, -8), (4, -9), (3, -9), (2, -8)); return f.cell()
def back():
    f = Fig()
    for g in (-1, 1): f.solid(poly((g * 6 - 3, -5), (g * 6 + 2, -5), (g * 6 + 2, 0), (g * 6 - 3, 0)), *SKIN, d=1, up=1)
    f.part(tube((0, -9, 7), (0, -8.6, 7), smooth=False), 'n')
    for x, y, d, L in ((-1, -14, 98, 12), (2, -14, 80, 12), (-4, -13, 122, 12), (5, -13, 58, 12), (-6, -11, 146, 12), (6, -11, 34, 12), (-6, -8, 168, 11), (6, -8, 12, 11), (-5, -6, 190, 9), (5, -6, -10, 9),
                       (-2, -11, 112, 9), (3, -11, 68, 9), (-4, -9, 146, 9), (4, -9, 34, 9), (0, -8, 90, 9), (-3, -6, 206, 6), (3, -6, -26, 6)): quill(f, x, y, d, L)
    return f.cell()
def dead():
    f = Fig()
    for x, y, d, L in ((-10, -4, 172, 10), (-9, -6, 156, 10), (-6, -7, 140, 11), (8, -7, 52, 9), (-2, -8, 124, 9)): quill(f, x, y, d, L)
    f.solid(tube((-8, -5, 3.6), (0, -6, 4.8), (8, -5, 3.8)), *SKIN, d=2, up=1); f.solid(tube((-5, -7.4, 1.8), (6, -7.4, 2), smooth=False), 'o', 's', 's', d=1, up=1, edge=False)
    for x, l in ((-6, -2), (5, 2)): f.solid(tube((x, -8, 2), (x + l * .8, -10.6, 1.7), (x + l * 2, -11, 1.5)), *SKIN, d=1, up=1)
    for x, y, d, L in ((-6, -2, 184, 9), (0, -2, 176, 8), (5, -2, 172, 7)): quill(f, x, y, d, L)
    f.solid(poly((8, -9), (13, -9), (19, -5), (19, -2), (14, -1), (8, -1)), *SKIN, d=1, up=1); f.part({(18, -5), (19, -5), (18, -4), (19, -4)}, 'k', False)
    f.dots('k', (12, -7), (14, -7), (13, -6), (12, -5), (14, -5)); f.dots('r', (17, -2), (18, -2), (17, -1), (18, -1), (19, -1)); return f.cell()
def shot(d): f = Fig(); a = math.radians(d); quill(f, -6 * math.cos(a), 6 * math.sin(a), d, 13, 1.7); return Cell(ink(f.px))
named = [('walk1_r', side(0)), ('walk2_r', side(1)), ('walk1_d', front()), ('walk1_u', back()), ('ball', ball(False)), ('burst', ball(True)), ('dead', dead()), ('fx_quill', shot(0)), ('fx_quillup', shot(28)), ('fx_quilldown', shot(-28))]
if __name__ == '__main__':
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'); write_cells(p, named)
    open(p, 'a').write('cell walk2_d like walk1_d\ncell walk2_u like walk1_u\n')
