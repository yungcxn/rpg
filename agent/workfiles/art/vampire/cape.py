# cape.py: the walking coat as cloth: pinned at the shoulders, still over the body, every px below and beside it led by a field; the
# edge is inked again after. a wave runs from the shoulders out to the points (picked
# 2026-12-23 over air filling it and a glide). px of the coat's grid (count_coat_*.txt), the head's bob apart
from math import cos, pi, sin
ROWS = 13  # below them the soles
REACH = {1: 3.0, 2: 3.0, 3: 4.0}
def lead(f, l, i, x, y, mid, half):
    """how far the cloth at x, y is from its rest"""
    # seen from ahead the side points (row 4) stand still, moving they read as arms: the hem below does it all
    v = min(1.0, max(0.0, y / (ROWS - 1) if f == 'right' else ((y - 4) / (ROWS - 5)))) ** (1 if f == 'right' else 1.2)
    s = x - mid; side = 1 if s > 0 else -1; p = 2 * pi * i / 6; a = REACH[l] * (1 if f == 'right' else 1.15)
    body = 3.0 if f != 'right' else 1.0; w = min(1.0, max(0.0, (abs(s) - body) / max(1.0, half - body)))
    if f == 'right': w = w if s < 0 else 0.0
    elif side > 0: p += 0.7  # the halves never beat together
    hang = w * (0.25 + 0.75 * v) if f == 'right' else w ** 0.7 * v
    q = p - 1.5 * pi * w - 0.6 * pi * v
    return side * 0.45 * a * hang * cos(q), -0.7 * a * hang * (sin(q) + 0.35)
def flow(coat, f, l, i):
    """{(x, y): glyph} of the coat in frame i of six"""
    at = lambda x, y: coat[y][x] if 0 <= y < ROWS and 0 <= x < len(coat[y]) else '.'
    ink = [(x, y) for y in range(ROWS) for x in range(len(coat[y])) if at(x, y) != '.']; lo, hi = min(x for x, _ in ink), max(x for x, _ in ink)
    mid = 18.5 if f != 'right' else 16.5; half = max(mid - lo, hi - mid) if f != 'right' else mid - lo; out, came = {}, {}
    points = {(x, y) for x, y in ink if sum(at(x + a, y + b) != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2}
    for y in range(-6, ROWS + 2):
        for x in range(lo - 9, hi + 10):
            a, b = x, y
            for _ in range(8):
                dx, dy = lead(f, l, i, a, b, mid, half); a, b = (a + x - dx) / 2, (b + y - dy) / 2
            c = at(int(a + 0.5), int(b + 0.5))
            if c != '.': out[x, y] = c; came[x, y] = (int(a + 0.5), int(b + 0.5))
    near = lambda x, y: sum((x + a, y + b) in out for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    for _ in range(3):  # no tooth and no notch of one px in its edge, but the drawn points
        for q in [q for q in out if near(*q) < 2 and q[1] > 0 and came.get(q) not in points]: del out[q]
        for q in [(x, y) for x in range(lo - 9, hi + 10) for y in range(1, ROWS) if (x, y) not in out and near(x, y) > 2]: out[q] = 'k'
    for x, y in [q for q in out if any((q[0] + a, q[1] + b) not in out for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]:
        if y > 0: out[x, y] = 'k'
    return out
