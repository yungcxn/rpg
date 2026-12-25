"""flight: his dodge, a low glide a hand above the grass, a little longer than the player's roll (67 px in 27 ticks); each age flies its own way
a frame is 2 ticks. python3 flight.py skim <facing>: the three levels under each other -> scratch/dragon/flight_skim_<facing>.png"""
import gait
from gait import *

FAR = {'skim': (74, 90, 106)}
def curve(P, n):
    """places (frame, value) -> a smooth value a frame, never past its neighbours"""
    out = []; S = [(b[1] - a[1]) / (b[0] - a[0]) for a, b in zip(P, P[1:])]; T = [0.] + [0. if u * v <= 0 else 2 * u * v / (u + v) for u, v in zip(S, S[1:])] + [0.]
    for i in range(n):
        j = max(0, min(len(S) - 1, sum(1 for p in P[1:] if p[0] <= i))); (a, y0), (b, y1) = P[j], P[j + 1]; h = b - a; u = clamp((i - a) / h)
        out.append((2 * u ** 3 - 3 * u * u + 1) * y0 + (u ** 3 - 2 * u * u + u) * h * T[j] + (3 * u * u - 2 * u ** 3) * y1 + (u ** 3 - u * u) * h * T[j + 1])
    return out
def flown(keys, name, lv, lift, pace, hits, **more):
    """keys: his poses, lift and pace: curves of (frame, value), pace scaled so that he goes FAR; more: curves for other numbers"""
    M = keyed(keys); n = len(M); up = curve(lift, n); G = curve(pace, n); k = FAR[name][lv - 1] / sum(G); C = {a: curve(P, n) for a, P in more.items()}
    for i, m in enumerate(M): m['lift'] = max(0., up[i]); m.update({a: c[i] for a, c in C.items()})
    return [Frame(m, 2, G[i] * k, hits.get(i, '')) for i, m in enumerate(M)]
def mane_(lv, up=0.): return (0 + up * .5, -.35 + up * .4, .15 + up * .4)[lv - 1]
def crouch(lv, **more): return {**COIL, 'mane': mane_(lv), 'hip': (-1, 3.4), 'chest': (-2, 4.4), 'fly': .9, **more}
def skim(lv):
    """flat out over the grass, wings open: 1 rocks from side to side, 2 trails his long legs, 3 lies still as a blade, and the ground burns behind him"""
    air = (16, 17, 19)[lv - 1]; end = 3 + air; n = end + 9; long = dict(hip=(-2, -2.5), chest=(4, .5), head=(6, 3), tail=.5, hot=2, grin=lv == 3, fly=1, mane=mane_(lv), fn=(-4, 5), ff=(-6, 5), hn=(-9, 5), hf=(-11, 5)); rest_ = {**long, 'head': (5, 2), 'hip': (-1, -2)}; feel = {**long, 'chest': (1, -2.5), 'head': (3, 1), 'grin': 0, 'fn': (7, 3), 'ff': (6, 3), 'hn': (-3, 2), 'hf': (-4, 2)}
    keys = [(0, crouch(lv, fly=.4), ease), (3, crouch(lv), ease), (6, long, ease), (end - 5, rest_, ease), (end - 1, feel, ease), (end + 1, dict(hip=(1, 2.8), chest=(-2.5, 1), head=(-1, 0), fly=.9, tail=.2, hot=1, mane=mane_(lv, .6), fn=(6, 0), ff=(7, 0), hn=(3, 0), hf=(4, 0)), ease), (end + 5, dict(SETTLE, fly=.25, mane=mane_(lv)), ease), (n, {}, ease)]
    rock = (.5, .16, .05)[lv - 1]; bank = [(0, 0), (4, 0)] + [(6 + j * 4, rock * (1 if j % 2 else -1) * (1 - j * .06)) for j in range((air - 4) // 4 + 1)] + [(end, 0), (n, 0)]
    beat = [(0, .2), (3, .75), (6, -.3), (9, .12), (end - 5, .02), (end - 1, .45), (end + 1, .8), (n, 0)]; high = (6, 7, 7)[lv - 1]
    hits = {4: 'go', end: 'skid', end + 1: 'skid', end + 2: 'skid'}; hits.update({i: 'wake' for i in range(6, end - 1)})
    return flown(keys, 'skim', lv, [(0, 0), (3, 0), (6, high), (10, high - 1.5), (14, high - .5), (end - 3, high - 2), (end, 0), (n, 0)], [(0, 0), (3, .2), (5, 1.1), (8, 1), (end - 3, .85), (end, .6), (end + 4, .12), (n, 0)], hits, beat=beat, bank=bank, trail=[(0, 0), (4, .3), (7, 0), (n, 0)])
gait.__dict__.update(skim=skim)
def sheet_(name, facing, cols=10, k=2, w=104, h=100):
    from multiprocessing import get_context
    jobs = []
    for lv in (1, 2, 3): N = len(moves(name, lv)); jobs += [(name, min(N - 1, 1 + round(j * (N - 8) / (cols - 1))), lv, facing) for j in range(cols)]
    got = get_context('fork').Pool(10).map(one, jobs, 1); o = Image.new('RGB', (cols * w, 3 * h), RGB['l'][:3])
    for j, (job_, px) in enumerate(zip(jobs, got)):
        up = round(moves(name, job_[2])[job_[1]].m['lift']); x0, y0 = j % cols * w + w // 2, j // cols * h + h - 12
        for (x, y), c in px.items():
            if 0 <= x0 + x < o.width and 0 <= y0 + y - up < o.height: o.putpixel((x0 + x, y0 + y - up), RGB[c][:3])
        for x in range(-6, 7): o.putpixel((x0 + x, y0 + 3), RGB['g'][:3])
    o.resize((o.width * k, o.height * k), 0).save(f'{ROOT}/agent/scratch/dragon/flight_{name}_{facing}.png')
if __name__ == '__main__': sheet_(*sys.argv[1:3])
