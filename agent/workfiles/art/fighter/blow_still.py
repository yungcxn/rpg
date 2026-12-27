# blow_still.py: the stillness. the meadow's hair stands on end round him: 1 blades upright, 2 black needles that lean to the fist
# like iron filings, 3 the dew has left the blades and hangs. outside the wind goes on and stops at the rim. px round his feet, y down
from blow_man import *
FLAT = .46                                          # the ground plane seen from above: how far a px of depth is up the view
def rim(a, seed=2): return 1 + .13 * math.sin(a * 2 + seed) + .09 * math.sin(a * 3 - seed * 1.7) + .06 * math.sin(a * 5 + seed * .6)     # an uneven shore
@functools.lru_cache(maxsize=None)
def spots(step, seed=2, R=74):                      # where tufts stand: a shaken lattice; (x, y, d how far the still must reach to raise it, v its own number)
    out = []; n = math.ceil(R * 1.3 / step)
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            x = (i + .5 * (j & 1)) * step + (noise2(i, j, seed) - .5) * step * .9; y = j * step * .9 + (noise2(i, j, seed + 7) - .5) * step * .8; d = math.hypot(x, y) / rim(math.atan2(y, x), seed); v = noise2(i, j, seed + 3)
            if d <= R and v < .5 + d / 60: out.append((x, y * FLAT, d, v))
    return sorted(out, key=lambda q: q[1])
def blade(px, x, y, h, lean, tones, wide=1):        # one blade from its foot up, tones from tip to foot
    for k in range(h): c = tones[min(len(tones) - 1, (h - 1 - k) * len(tones) // h)]; X = round(x + lean * (k / max(1, h - 1)) ** 1.6); [px.__setitem__((X + w, round(y) - k), c) for w in range(wide if k < h * .55 else 1)]
STEP = (5.2, 7, 6)
def tuft(px, level, x, y, h, v, fist, lay=0):       # lay: px its tips are laid over (wind, the wave)
    if h < 1: return
    if level == 2: t = max(-1, min(1, (fist[0] - x) / 30)); blade(px, x, y, h + 1, t * h * .5 + lay, 'nkk', 2); blade(px, x + 3, y, max(1, h - 4), t * h * .3 + lay, 'nk', 1)
    else: [blade(px, x + a, y + (a == 0), max(1, h - e), lay, ('ggg' if level == 1 else 'yggg') if a == 0 else 'ggg') for a, e in ((-2, 2 + int(v * 9) % 2), (0, 0), (2, 1 + int(v * 17) % 3))]
def tall(level, x, y, d, v, r):                     # how high it stands when the still reaches r: his shins and boots stay free, the rim is the highest
    up = min(1, (r - d) / 6)
    if up <= 0 or (abs(x) < 18 and -9 < y < 5 if level == 1 else (x / 23) ** 2 + ((y + 2) / 10) ** 2 < 1): return 0
    return round((7.5 + v * 3.5 + 3 * max(0, 1 - (r - d) / 9)) * up * (.6 if y > 0 and abs(x) < 22 and y < 9 else 1))
def rows_(level, r, fist=(-13, -9), lay=None):      # -> {foot row: px}: tufts by depth, so that who stands among them stands among them
    out = {}
    for x, y, d, v in spots(STEP[level - 1]):
        if d < r and (h := tall(level, x, y, d, v, r)) > 0: tuft(out.setdefault(round(y / 2) * 2, {}), level, x, y, h, v, fist, lay(x, y, d) if lay else 0)
    return out
def still(level, r, fist=(-13, -9)):                # -> (behind him, before him), for sheets
    B, F = {}, {}; [(B if y < 0 else F).update(q) for y, q in sorted(rows_(level, r, fist).items())]; return B, F
DROP = ('W\ny', 'W.\nWy\nyb', '.W.\nWWy\nyyb\n.b.')
def drops(r, lift=1.0):                             # (x, y, up, which): hung at their own heights, none before his face
    out = []
    for x, y, d, v in spots(11.5, 4):
        up = (7 + (v * 71 % 1) * 24) * lift * min(1, max(0, (r - d) / 7))
        if up < 1 or abs(x) < 22 and y - up > -44: continue
        out.append((x, y, up, min(2, int((v * 37 % 1) * 3))))
    return out
def dew(r, lift=1.0):
    S, D = {}, {}
    for x, y, up, k in drops(r, lift): S.update({(round(x) + a, round(y)): 'g' for a in (0, 1)}); D.update(ink(block(DROP[k], (x, y - up), 0)))
    return S, D
def wind(t, r, x0, x1, y0, y1, seed=1):             # outside: tufts bowed by gusts that run over the meadow, torn streaks between them that stop at the shore
    px = {}; out = lambda x, y, m: math.hypot(x, y / FLAT) > r * rim(math.atan2(y / FLAT, x)) + m
    for n in range(int((x1 - x0) * (y1 - y0)) // 300):
        x, y = x0 + noise2(n, 1, seed) * (x1 - x0), y0 + noise2(n, 2, seed) * (y1 - y0); g = .5 + .5 * math.sin(t * .22 + x * -.06 + y * .05)
        if out(x, y, 4): [blade(px, x + d, y, 4, 1 + g * (5 - e), 'gg') for d, e in ((0, 0), (2, 1))]
    W = x1 - x0 + 60
    for n in range(7):
        L = 12 + round(noise2(n, 3, seed) * 14); x = x0 - 30 + (noise2(n, 5, seed) * W + t * (2.2 + noise2(n, 6, seed))) % W; y = y0 + (n + noise2(n, 7, seed)) / 7 * (y1 - y0)
        for i in range(L):
            X, Y = x + i, y + math.sin((i + n * 9) / 9) * 1.6
            if out(X, Y, 2) and noise2(i // 3, n, 3) > .15: px[round(X), round(Y)] = 's'
    return px
