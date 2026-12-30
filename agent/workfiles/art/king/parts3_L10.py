# parts3_L10.py: what L10, L13, L14 share: eased keys over the loop, a crown lit from the left on every side, cloth that swings from the shoulder, small things that fall and lie
from parts3_L11 import *
def keys(t, *ks):                                     # (step, value) pairs, eased between, round the loop of 24
    t = ks[0][0] + (t - ks[0][0]) % N; ks = [*ks, (ks[0][0] + N, ks[0][1])]
    for (a, u), (b, v) in zip(ks, ks[1:]):
        if a <= t <= b: return u + (v - u) * ease((t - a) / max(.01, b - a))
def topped(fr, g, tilt=.12, dip=1, wide=4, y=-16, dx=0):   # a crown by its lowest row round the brow; never mirrored, so its light stays on the left
    r = g.split(); px = rows(-(len(r[0]) + 1) // 2 + dx, y - len(r), g); k = {'right': -tilt, 'left': tilt}.get(fr.dir, 0); return move(bend(px, k, dip, wide), 0, fr.bob)
def swing(fr, t, walk=1.4, idle=.5, lag=0.):          # how far a hem hangs to a side: once a stride pair behind the step, a slow breath standing
    return walk * wave(t, 4, lag) if fr.act == 'walk' else idle * wave(t, 1, lag)
def line(x0, y0, x1, y1, c='su'):                     # one px wide, letters in turn
    n = max(abs(round(x1 - x0)), abs(round(y1 - y0)), 1); return {(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)): c[i % len(c)] for i in range(n + 1)}
def fall(fr, a, x, y, floor, pics, lie, g=.34, vx=0.):   # a thing let go at x, y a steps ago: it drops by its pictures, lies as lie says, stays behind when he walks
    if a < 0: return {}
    dx, dy = drift(fr, a); down = g * a * a; z = y + down
    if z < floor: p = pics[int(a) % len(pics)]; return rows(round(x + vx * a + dx * .4), round(z + dy * .4), p)
    b = a - math.sqrt(max(0, floor - y) / g); i = int(b / 2.5); return rows(round(x + vx * a + dx), round(floor + dy), lie[i]) if i < len(lie) else {}
def inside(px): return {p: c for p, c in px.items() if -33 < p[0] < 32 and -45 < p[1] < 20}
def side(fr, t): return at(fr.act, 'right', t) if fr.dir == 'left' else fr
