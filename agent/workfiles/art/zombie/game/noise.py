# noise.py: the pen's rule for who came out of the old screen (runner_moves.py, guest.py): it is a picture still. px in, px out, t in frames of 2 ticks, seed: 3 x who it is
#   lines(px, t, tear, seed): a dark line rolls down it, a strip slips now and then; tear 0 to 1: it comes apart in strips. of its tellymix.py lines, laid on every picture
#   trail(px, way, v, t, seed): what it leaves in the air when it is fast, v px gone in 5 frames, under it: from the side its lines pulled long, from the front and behind its lines left standing where it was
#   Home(px of who, who, way, (dx, dy) from its feet to the middle of the glass, low, seed).px(k), k 0 to 23, round its feet: what is left of it goes home, strips low over the grass, the nearest first
# python3 noise.py: scratch/zombie/tight/noises.txt, cases to port against
import math, os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'), os.path.dirname(os.path.abspath(__file__))]
from tellymix import lines, noise2, lerp
N = 24; WIDE = ((13, 20, 15), (15, 25, 19), (24, 24, 26))
def trail(px, f, v, t, seed):
    out = {}; pale = seed < 21
    if v <= 9: return out
    top = min(y for _, y in px); rows = {}
    for x, y in px: a, b = rows.get(y, (x, x)); rows[y] = min(a, x), max(b, x)
    if f == 'right':
        for y in range(top + 3, -2, 4):
            if y not in rows or noise2(y, t // 3, seed) < .3: continue
            edge = rows[y][0]; l = v * (.4 + .7 * noise2(y, t // 2, seed + 1))
            for i in range(1, round(l)):
                x = edge - i
                if noise2(x // 3, y, seed) < i / l * .9: continue
                out[x, y] = ('W' if i < l * .4 else 'g') if pale else 'g' if i < l * .4 else 'k'; out.setdefault((x, y + 1), 'k')
        return out
    s = 1 if f == 'down' else -1                      # down: what it leaves stands over it on the view, else under it
    for y in range(top + 2, -1, 3):
        if y not in rows: continue
        a, b = rows[y]; back = v * (.35 + .65 * noise2(y, t // 3, seed)); c = (a + b) / 2
        for j in (.5, 1):                             # each line stands twice, the older one shorter and broken
            Y = round(y - s * back * j); h = (b - a) / 2 * (1.05 - .45 * j)
            for x in range(round(c - h), round(c + h) + 1):
                if noise2(x // 3, Y, seed + t // 2) < .25 + .5 * j: continue
                out[x, Y] = ('W' if j < 1 else 'g') if pale else 'g' if j < 1 else 'k'; out.setdefault((x, Y + 1), 'k')
    return out
class Home:
    def __init__(s, kind, f, glass, high):            # glass: its middle from where it fell; high: the height of its glass, px
        s.kind, s.f, s.g, s.H = kind, f, glass, high; s.seed = seed = kind * 11; wide, tall, m = WIDE[kind - 1]; s.far = math.dist((0, 0), glass) + wide; wide *= 1 if f == 'right' else .62
        s.S = [((noise2(i, 1, seed) * 2 - 1) * wide, -1 - tall * i / m, 8 + 10 * noise2(i, 2, seed), noise2(i, 3, seed)) for i in range(m)]
    def px(s, k):
        out = {}; gx, gy = s.g; side = s.f == 'right'
        for x, y, l, z in s.S:
            wait = 4 * (abs(x - gx) if side else math.dist((x, y), s.g)) / s.far + 7 * z; e = (k - wait) / (N - 11)
            if e >= 1: continue
            e = max(0, e) ** 1.7; X = lerp(x, gx, e); Y = lerp(y, gy + (y + 14) * .02 * s.H, min(1, e * 1.1) if side else e) + 1.6 * math.sin(k * .8 + z * 9) * (1 - e); long = l * (.6 + 1.6 * math.sin(min(1, e * 1.2) * math.pi)) if side else l * (1.1 - .55 * e); x0 = X if side else X - long / 2
            for i in range(round(long)):
                u = x0 + i
                if side and u - gx < -2 or noise2(round(u) // 3, round(Y), k // 2) < i / long * .5: continue
                a = round(u), round(Y); out[a] = 'W' if i < long * .45 else 'g'; out.setdefault((a[0], a[1] + 1), 'k')
                if not side and .1 < e < .9 and i % 3 == 0: b = a[0], a[1] + (2 if gy < 0 else -2); out.setdefault(b, 'g')      # it is pulled long the way it goes
        return out
if __name__ == '__main__':
    import runner_moves as R; O = []; put = lambda px: ' '.join(f'{x},{y},{c}' for (x, y), c in sorted(px.items())); most = 0
    for K in (1, 2, 3):
        for f in ('right', 'down', 'up'):
            fr = R.moves('run', f, K)
            for i in range(0, len(fr), 3):
                px = fr[i].L['']; t = 7 * i + K; tear = (0, 0, .3, .62)[i % 4]; a = lines(px, t, tear, K * 3); b = trail(px, f, 24, t, K * 7); most = max(most, len(a) + len(b)); O += [f'lines {K} {f} {i} {t} {tear} : {put(a)}', f'trail {K} {f} {i} {t} 24 : {put(b)}']
            h = Home(K, f, dict(right=(-60, -12), down=(-15, -45), up=(-15, 20))[f], 12); O += [f'home {K} {f} {k} : {put(h.px(k))}' for k in range(0, N, 4)]
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/noises.txt'), 'w').write('\n'.join(O) + '\n'); print(len(O), 'cases, most px', most)
