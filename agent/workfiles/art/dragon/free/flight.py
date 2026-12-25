"""flight: his dodge, three small flights to pick from, each age flies its own way: gale one great beat throws him up and over, skim he glides a hand above the ground, stoop he climbs, shuts his wings and falls on the spot
all are longer than the player's roll (67 px in 27 ticks); a frame is 2 ticks. python3 flight.py <move> <facing>: the three levels under each other -> scratch/dragon/flight_<move>_<facing>.png"""
import gait
from gait import *

FAR = {'gale': (76, 92, 108), 'skim': (84, 104, 124), 'stoop': (72, 84, 96)}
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
def climbs(lv, **more): return dict(hip=(-1, 2.5), chest=(2, -5), head=(3, -2), tail=0., mane=mane_(lv), hot=2, grin=0, fly=1, fn=(3, 5), ff=(1, 6), hn=(-8, -1), hf=(-10, 0), **more)
def hangs_(lv, **more): return dict(hip=(0, -.5), chest=(2, -1.5), head=(4, 1.5), tail=.45, mane=mane_(lv, .4), hot=1.4, fly=1, fn=(-1, 6), ff=(-3, 6), hn=(-6, 4), hf=(-8, 4), **more)
def flares(lv, **more): return dict(hip=(1, 2.5), chest=(-2, -5), head=(1, 0), tail=.8, mane=mane_(lv, .7), hot=1.4, fly=1, fn=(5, 6), ff=(6, 5), hn=(5, 1), hf=(4, 1), **more)
def struck_(lv, **more): return {**STRUCK, 'mane': mane_(lv), 'hot': 2, **more}
def gale(lv):
    """1: three hasty beats, each lifts him a little; 2: a great beat and a small one; 3: one, and the air does the rest"""
    air = (17, 19, 21)[lv - 1]; end = 3 + air; low = lambda n: struck_(lv, fly=.75, beat=-.1, grin=lv == 3)
    keys = [(0, crouch(lv, fly=.5), ease), (3, crouch(lv), ease), (6, climbs(lv), snap), (3 + air // 2, hangs_(lv), ease), (end - 3, flares(lv), ease), (end, low(0), heavy), (end + 1, low(0), ease), (end + 5, dict(SETTLE, fly=.2, beat=.1, mane=mane_(lv)), ease), (end + 8, {}, ease)]
    beat = [[(0, .3), (3, 1), (5, -.9), (8, .8), (10, -.8), (13, .8), (15, -.5), (18, .7), (20, .1), (28, 0)], [(0, .2), (3, 1), (6, -1), (11, .8), (14, -.45), (19, .85), (22, .1), (30, 0)], [(0, .2), (3, 1), (6, -1), (9, -.85), (14, .12), (18, .1), (21, .8), (24, .1), (32, 0)]][lv - 1]
    lift = [[(0, 0), (3, 0), (6, 8), (8, 8.5), (11, 13), (13, 12.5), (15, 13), (20, 0), (28, 0)], [(0, 0), (3, 0), (7, 13), (11, 15), (15, 17), (22, 0), (30, 0)], [(0, 0), (3, 0), (7, 15), (12, 20), (17, 17), (24, 0), (32, 0)]][lv - 1]
    hits = {4: 'gust', end: 'land'}; hits.update(({9: 'puff', 14: 'puff'}, {13: 'puff'}, {})[lv - 1])
    return flown(keys, 'gale', lv, lift, [(0, 0), (3, .15), (5, 1), (9, .95), (end - 3, .8), (end, .55), (end + 3, .12), (end + 8, 0)], hits, beat=beat, trail=[(0, 0), (3, 0), (4, .5), (7, 0), (10, -.3), (14, 0), (end + 8, 0)])
def skim(lv):
    """flat out over the grass, wings open: 1 rocks from side to side, 2 trails his long legs, 3 lies still as a blade, and the ground burns behind him"""
    air = (18, 20, 23)[lv - 1]; end = 3 + air; n = end + 9; long = dict(hip=(-2, -2.5), chest=(4, .5), head=(6, 3), tail=.5, hot=2, grin=lv == 3, fly=1, mane=mane_(lv), fn=(-4, 5), ff=(-6, 5), hn=(-9, 5), hf=(-11, 5)); rest_ = {**long, 'head': (5, 2), 'hip': (-1, -2)}; feel = {**long, 'chest': (1, -2.5), 'head': (3, 1), 'grin': 0, 'fn': (7, 3), 'ff': (6, 3), 'hn': (-3, 2), 'hf': (-4, 2)}
    keys = [(0, crouch(lv, fly=.4), ease), (3, crouch(lv), ease), (6, long, snap), (end - 5, rest_, ease), (end - 1, feel, ease), (end + 1, dict(hip=(1, 2.8), chest=(-2.5, 1), head=(-1, 0), fly=.9, tail=.2, hot=1, mane=mane_(lv, .6), fn=(6, 0), ff=(7, 0), hn=(3, 0), hf=(4, 0)), ease), (end + 5, dict(SETTLE, fly=.25, mane=mane_(lv)), ease), (n, {}, ease)]
    rock = (.5, .16, .05)[lv - 1]; bank = [(0, 0), (4, 0)] + [(6 + j * 4, rock * (1 if j % 2 else -1) * (1 - j * .06)) for j in range((air - 4) // 4 + 1)] + [(end, 0), (n, 0)]
    beat = [(0, .2), (3, .75), (6, -.3), (9, .12), (end - 5, .02), (end - 1, .45), (end + 1, .8), (n, 0)]; high = (6, 7, 7)[lv - 1]
    hits = {4: 'go', end: 'skid', end + 1: 'skid', end + 2: 'skid'}; hits.update({i: 'wake' for i in range(6, end - 1, 2)})
    return flown(keys, 'skim', lv, [(0, 0), (3, 0), (6, high), (10, high - 1.5), (14, high - .5), (end - 3, high - 2), (end, 0), (n, 0)], [(0, 0), (3, .2), (5, 1.1), (8, 1), (end - 3, .85), (end, .6), (end + 4, .12), (n, 0)], hits, beat=beat, bank=bank, trail=[(0, 0), (4, .3), (7, 0), (n, 0)])
def stoop(lv):
    """beats up over their heads, hangs, shuts his wings and drops head first: 1 needs three beats and lands on his nose, 3 one and a half, and the ground answers"""
    top = (11, 12, 13)[lv - 1]; end = top + 8; n = end + 10; dive = dict(hip=(-2, -11), chest=(4, 5), head=(2, 10), wing=-1, tail=1, hot=2, grin=lv > 1, mane=mane_(lv), fn=(-3, 6), ff=(-5, 6), hn=(-8, 7), hf=(-10, 7)); blow = struck_(lv, hip=((2, -4), (1, -2), (0, 1))[lv - 1], chest=(2, 5), head=((3, 6), (3, 4.5), (3, 4))[lv - 1], wing=.6, flap=-2)
    keys = [(0, crouch(lv, fly=.5), ease), (3, crouch(lv), ease), (6, climbs(lv), snap), (top, {**hangs_(lv), 'chest': (0, -4), 'head': (3, 2)}, ease), (top + 3, {**dive, 'fly': 0.}, ease), (end - 1, dive, ease), (end, blow, ease), (end + 2, blow, ease), (end + 6, dict(SETTLE, mane=mane_(lv)), ease), (n, {}, ease)]
    beat = [[(0, .3), (3, 1), (5, -.9), (7, .8), (9, -.8), (11, .9), (14, 1), (n, 0)], [(0, .2), (3, 1), (6, -1), (9, .7), (11, -.4), (13, .8), (15, 1), (n, 0)], [(0, .2), (3, 1), (6, -1), (10, .5), (13, .9), (16, 1), (n, 0)]][lv - 1]; high = (24, 29, 33)[lv - 1]
    hits = {4: 'gust', end: 'slam'}; hits.update(({8: 'puff'}, {10: 'puff'}, {})[lv - 1])
    return flown(keys, 'stoop', lv, [(0, 0), (3, 0), (6, high * .5), (top, high), (top + 2, high), (top + 5, high * .6), (end, 0), (n, 0)], [(0, 0), (3, .1), (6, .8), (top, .6), (top + 3, .75), (end - 1, 1.5), (end + 1, .15), (n, 0)], hits, beat=beat, trail=[(0, 0), (3, 0), (4, .5), (7, 0), (top, 0), (n, 0)])
gait.__dict__.update(gale=gale, skim=skim, stoop=stoop)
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
