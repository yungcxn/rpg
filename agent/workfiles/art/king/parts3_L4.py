# parts3_L4.py: what the sets L4, L5, L6 share: crowns out of half grids with a dark side, a crown as a ring in the air (back and front half), chips, gold horsemen, flags on a line
from parts3_L1 import *
SHADE = {'W': 's', 's': 'o', 'o': 'u', 'u': 'w', 'r': 'w', 'y': 'b', 'b': 'n', 'e': 'i', 'i': 'p'}
def sym(text, low, shade=SHADE, own=''):               # the left half given (its right edge is x -1), the right half mirrored one tone darker; own: letters that keep their tone
    g = text.split(); n = max(map(len, g)); l = rows(-n, low - len(g) + 1, ' '.join(r.rjust(n, '.') for r in g))
    return {**{p: c if c in own else shade.get(c, c) for p, c in mirror(l).items()}, **l}
def drop(t, start, hold, land, high):                  # up from start, held, falls so that it lands at land, one small hop after it
    if t < start: return 0
    if t < start + 4: return round(high * ease((t - start + 1) / 4))
    if t < land - 1: return high
    return max(0, high - 2) if t < land else 1 if land + 1 <= t < land + 3 and high > 1 else 0
METAL = dict(gold='WsouwW', silver='WWybnW', copper='sououw'[:5] + 's')
def hoop(cx, cy, rx, ry, h, pts, metal, tilt=0., inner=None):   # a crown seen as an ellipse; pts: (angle in degrees, 0 right, 90 towards us; height; lean outward; width) -> back half, front half
    hi, body, mid, low, deep, gl = {'gold': 'Wsouws', 'silver': 'WWybnW', 'copper': 'eouwks'}[metal]; back, front = {}, {}
    for i in range(math.floor(cx - rx), math.ceil(cx + rx) + 1):
        u = (i - cx) / rx
        if abs(u) > 1: continue
        d = math.sqrt(1 - u * u) * ry; yf, yb = round(cy + d + tilt * u), round(cy - d + tilt * u)
        for k in range(h): back[i, yb - k] = low if k == h - 1 else deep
        for k in range(h): front[i, yf - k] = (hi if u < -.45 else body if u < .35 else mid) if k == h - 1 else (body if u < -.1 else mid if u < .6 else low) if k else (mid if u < .1 else low)
    for a, high, lean, wide in pts:
        a = math.radians(a); c, s = math.cos(a), math.sin(a); x0, y0 = cx + rx * c, cy + ry * s + tilt * c - h; o = front if s >= -.05 else back
        for k in range(high):
            v = k / max(1, high - 1); w = max(1, round(wide * (1 - v) + .2)); xm = x0 + lean * c * v ** .8; y = round(y0 - k + s * lean * .25 * v); a0 = round(xm - w / 2 + .01)
            for j in range(w):
                right = j >= w / 2 if w > 1 else c > .3
                o[a0 + j, y] = (low if j == 0 else deep) if o is back else (hi if j == 0 and c < .3 else body) if not right else mid if c < .6 else low if w > 1 and j == w - 1 else mid
    return back, front
CHIP = {'gold': ('..W .Ws Ws. so.', 's.. .so ..u', 'so. .u.'), 'silver': ('..W .Wy Wy. yb.', 'W.. .Wy ..b', 'Wy. .b.'), 'copper': ('..s .so so. ou.', 's.. .ou ..w', 'ou. .w.')}
def chips(x, y, age, metal, side=1):                   # one spark struck off an edge: it jumps out, falls, dies
    if not 0 <= age < 6: return {}
    dx, dy = ((0, 0), (2, -2), (4, -3), (5, -2), (6, 0), (7, 3))[age]; p = rows(-1, -1, CHIP[metal][min(2, age // 2)]); return move(p if side > 0 else mirror(p), x + side * dx, y + dy)
