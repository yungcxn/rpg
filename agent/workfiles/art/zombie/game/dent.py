# dent.py: the dents in the door (doorslab_moves.py) as the game's pen draws them over its picture: numbers in, px out. each blow it took from the front leaves the next one of its level, heavy
# ones two; the leap throws all of them out again. face: the numbers of a face line, front, x y, ux uy, vx vy; they go through it, both sides show them
import math
from scene import noise2
import doorrot as R
DENTS = R.K.DENTS; TONES = {1: 'ko', 2: 'kw', 3: 'so'}      # deep in it, at its rim
def dents(level, n, front, x, y, ux, uy, vx, vy):
    out = {}; det = ux * vy - vx * uy
    if abs(det) < .06: return out
    for a, b, r in DENTS[level][:n]:
        r += .9; w, h = abs(ux) * r + abs(vx) * r + 1, abs(uy) * r + abs(vy) * r + 1; cx, cy = x + ux * a + vx * b, y + uy * a + vy * b
        for px in range(math.floor(cx - w), math.ceil(cx + w) + 1):
            for py in range(math.floor(cy - h), math.ceil(cy + h) + 1):
                u, v = ((px - x) * vy - vx * (py - y)) / det, (ux * (py - y) - (px - x) * uy) / det; d = math.hypot(u - a, (v - b) * 1.2) + (noise2(int(u * 1.3), int(v * 1.3), 5) - .5) * 1.8
                if d < r - .9 and (px, py) not in out and not hole(level, u, v): out[px, py] = TONES[level][d >= (r - .9) * .5]
    return out
def hole(level, u, v): return math.hypot((u - 5) * .8, v + .5) < 2.3 if level == 1 else math.hypot((u + 9) * .7, v - 5) < 2.6 or math.hypot(u - 9, (v + 4.5) * 1.4) < 1.9 if level == 2 else math.hypot(u - 3, (v - 6) * 1.1) < 3.1 or math.hypot((u + 10) * .9, v + 6.5) < 2.6
