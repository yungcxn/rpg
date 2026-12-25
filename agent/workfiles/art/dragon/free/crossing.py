"""crossing: his moves on the stage, three levels at once, his feet on real ground: film(name, facing). what his feet throw is the dust of his set: 1 it only flies, 2 it smoulders, 3 it burns and his prints glow
run: python3 crossing.py [<clip> ..]   -> scratch/dragon/moves/<clip>_<facing>.png, a strip; no name: every clip"""
import flight, gait
from gait import *

W_, H_ = 240, 150; TALL = 180       # a flight needs more air over him
OUT_ = f'{ROOT}/agent/scratch/dragon/moves'
CLIPS = {'stand': [('idle', 1)], 'walk': [('walk', 0)], 'run': [('run', 0)], **{n: [('idle', .2), (n, 1), ('idle', .4)] for n in flight.FAR}, 'brake': [('run', 1), ('run', 1), ('halt', 1), ('idle', .5)], 'struck': [('idle', .25), ('hurt', 1), ('idle', .2), ('sinks', 1), ('tired', 1), ('tired', 1), ('tired', 1), ('rises', 1), ('idle', .25)]}
WAY = dict(right=(1, 0), down=(0, 1), up=(0, -1)); FLAT = 1        # the game walks as many px down the picture as across it
FEET = {'hn': (-9, 0), 'hf': (-14, -3), 'fn': (3, 0), 'ff': (8, -3)}
def played(lv, clip, n=None):
    """[(Frame, px he is ahead)] of a clip; a walk or run goes on for n frames"""
    out = []; at = 0.
    for name, part_ in CLIPS[clip]:
        M = moves(name, lv); M = [M[i % len(M)] for i in range(n)] if part_ == 0 else M[:max(1, round(len(M) * part_))]
        for k in M: at += k.go; out.append((k, at))
    return out
def cloud(age, lv, size, drift, seed, life, long=1.):
    """one puff: low, torn, blown back, long: drawn out along the ground; at 2 its rim smoulders, at 3 the fire eats it from the ground up"""
    k = snap(age, -1, 5); gone = ease(age, life * .3, life); w = size * (.5 + .75 * k) * long; h = size * (.7 + .45 * k) * (1 - .35 * gone); lee = 1 if drift > 0 else -1; r = math.ceil(w) + 2
    thick = lambda x, up: 1.3 - (abs(x) / w) ** 2.4 - (up / (h * (.55 + .75 * clamp(.5 + lee * x / w / 2)) * (.6 + .8 * grain(x / 3, age * .12, seed + 3)))) ** 2 - 1.15 * gone - .5 * max(0, 2 - up) * grain(x / 2.4, 1, seed)
    o = torn((-r, r, math.ceil(h) + 2), thick, .25 * (1 if drift > 0 else -1), (size * .7, size * .42), age * .5, seed, ease(age, 1, life * .6))
    if lv > 1 and o:
        edge = (age - (5, 2)[lv - 2]) * h * (.12, .2)[lv - 2]; o = singe(o, lambda x, up: edge - up, seed, (.55, .95)[lv - 2]) if edge > 0 else o
    return {(x + round(drift * age), y): c for (x, y), c in o.items()}
def crumbs(age, seed, way, n, hot):
    """earth and sparks off his claws, thrown back"""
    o = {}
    for j in range(n):
        x, up, lies = fly(age, -way * (.5 + noise(j, seed)) + (noise(j, seed, 2) - .5) * 1.2, .9 + 1.3 * noise(j, seed, 3), .2)
        if lies < 4: c = ('W' if age < 3 else 's' if age < 6 else 'o') if hot and j % 2 else 'wu'[j % 2]; o[round(x), -round(up)] = c; o.setdefault((round(x) + 1, -round(up)), 'o' if hot and j % 2 else 'w')
    return o
def printed(age, side, lv):
    """3: his paw stays in the grass, an ember, then soot, then grass"""
    if age > 46: return {}
    P = ((0, 0), (1, 0), (0, 1), (1, 1), (3, -1), (3, 1), (2, 2)) if side else ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (-1, -1), (1, -1), (3, -1)); return {(x - 1, y): 's' if age < 5 and y == 0 else 'o' if age < 12 + 5 * noise(x, y) else 'u' if age < 20 + 6 * noise(x, y, 3) else 'w' if age < 32 or noise(x, y, 5) > (age - 32) / 14 else None for x, y in P if y > -1 or age < 34}
def events(lv, T, facing):
    """(frame, x, y, kind) of what his feet do on the way, from his middle at the start"""
    out = []; dx, dy = WAY[facing]; K_ = red.AGE[lv][0]
    for i, (k, at) in enumerate(T):
        prev = T[i - 1][0] if i else T[0][0]
        for n, (fx, fy) in FEET.items():
            x = (fx + k.m[n][0]) * K_ * dx if dx else (6 if n[1] == 'f' else -6) * K_ * (1 if dy > 0 else -1); y = fy if dx else (k.m[n][0] * .6 + (0 if n[0] == 'f' else -5)) * dy
            if i and prev.m[n][1] > .4 >= k.m[n][1] and k.m['lift'] < .5: out.append((i, x + at * dx, y + at * dy * FLAT, 'step'))
        if k.hit in ('go', 'land', 'skid', 'wake'): out.append((i, (at + {'go': -12, 'wake': -16}.get(k.hit, 12)) * dx, (at + (-10 if k.hit == 'wake' else 0)) * dy * FLAT, k.hit))
    return out
def drawn_job(job): lv, facing, m, breath = job; return drawn_at(m, lv, facing, breath)
def shadow(k, lv, dx):
    """his shadow on the grass: smaller the higher he is, and his open wings lie in it"""
    r = (14, 16, 19)[lv - 1] if dx else (11, 13, 15)[lv - 1]; up = k.m['lift']; r -= round(min(4, up * .8) + max(0, up - 5) * .22); r = max(r, 7 + lv); deep = 3.6 - max(0, up - 5) * .03; o = {(i, j) for i in range(-r, r + 1) for j in range(-4, 5) if (i / r) ** 2 + (j / deep) ** 2 <= 1}
    if k.m['fly'] > .3 and up > 2:
        wide = gait.SPAN[lv] * k.m['fly'] * (1 - .55 * abs(k.m['beat'])) * (1 - up * .008); a, b = (9, 13 * wide) if dx else (34 * wide, 4.4)
        o |= {(i - 5 * (dx != 0), j) for i in range(-40, 41) for j in range(-14, 15) if a and b and (i / a) ** 2 + (j / b) ** 2 <= 1}
    return dict.fromkeys(o, 'g')
def furrow(E, t, lv):
    """along his way: two torn ribbons of dust on the grass, wide and red where he is, thin, burning, then soot where he was"""
    W = [(t - i, x, y) for i, x, y, kind in E if kind == 'wake' and 0 <= t - i < 15]; out = []
    if len(W) < 2: return out
    for s in (1, -1):
        o = {}
        for (a, x, y), (b, _, y1) in zip(W, W[1:]):
            lo, hi = sorted((round(y), round(y1)))
            for j in range(lo, hi + 1):
                age = mix(a, b, (j - y) / (y1 - y) if y1 != y else 0); k = clamp(age / 15); wide = (1.6, 2.3, 3)[lv - 1] * (1 - k ** 1.6) * (.65 + .7 * grain(j / 3.2, s, lv)); mid = s * (.22 * age + 1.6 * (grain(j / 6, s * 3, lv + 4) - .5))
                for i in range(-6, 12) if s > 0 else range(-11, 7):
                    if abs(i - mid) <= wide: edge = abs(i - mid) > wide - 1.1; hot = age - (99, 6, 3)[lv - 1] + 2 * grain(i / 2, j / 3, 7); o[i, j] = 'k' if hot > 7 else 'u' if hot > 5.5 else 'o' if hot > 3 or hot > 0 and edge else 's' if hot > 0 else 'u' if lv == 1 and age > 9 else 'w' if edge and i > mid else 'r'
        o = mend(o, 4) or o; out.append((o, s * (12 + lv * 3), 0))
    return out
def film(clip, facing):
    dx, dy = WAY[facing]; airy = clip in flight.FAR; H_ = TALL if airy else globals()['H_']; far = {'right': W_ + 96, 'down': (H_ + 66) / FLAT, 'up': (H_ + 72) / FLAT}[facing]; going = CLIPS[clip][0][1] == 0; n = round(far / (PACE[clip] * 2)) if going else None
    T = {lv: played(lv, clip, n) for lv in (1, 2, 3)}; N = n or max(len(t) for t in T.values()); [t.extend([t[-1]] * (N - len(t))) for t in T.values()]
    lane = ({1: (0, 63), 2: (0, 117), 3: (0, 174)} if airy else {1: (0, 42), 2: (0, 92), 3: (0, 144)}) if facing == 'right' else {1: (38, 0), 2: (107, 0), 3: (190, 0)} if airy else {1: (42, 0), 2: (116, 0), 3: (196, 0)}; ahead = {lv: T[lv][-1][1] for lv in T}
    def start(lv):
        if going: return (-48 + lane[lv][0], lane[lv][1]) if dx else (lane[lv][0], -8 if dy > 0 else H_ + 62)
        return ((W_ - ahead[lv]) / 2, lane[lv][1]) if dx else (lane[lv][0], H_ / 2 + 22 - ahead[lv] * dy * FLAT / 2)
    seen = {}; [seen.setdefault((lv, tuple(sorted(k.m.items())), getattr(k, 'breath', (0, 0))), (lv, facing, k.m, getattr(k, 'breath', (0, 0)))) for lv in T for k, _ in T[lv]]
    seen = {key: drawn_job(j) for key, j in seen.items()}; E = {lv: events(lv, T[lv], facing) for lv in T}; sc = Scene(W_, H_, False, 9)
    for t in range(N):
        sc.frame()
        for lv in (1, 2, 3):
            k, at = T[lv][t]; X, Y = start(lv); x, y = round(X + at * dx), round(Y + at * dy * FLAT); px = seen[lv, tuple(sorted(k.m.items())), getattr(k, 'breath', (0, 0))]; z = [0]
            put = lambda o, ox, oy, up=0, z=0: o and sc.put(Cell(o, True), round(X + ox), round(Y + oy), lift=round(up), shadow=False, z=z)
            sc.flat(Cell(shadow(k, lv, dx)), x + (-3 if dx else 0), y)
            if not dx: [sc.flat(Cell(o), round(X + ox), round(Y + oy)) for o, ox, oy in furrow(E[lv], t, lv)]
            for i, ex, ey, kind in E[lv]:
                a = t - i
                if a < 0: continue
                life, size = {'step': (11, (2.6, 3.4, 4.4)[lv - 1] * (1.45 if clip in ('run', 'brake') else 1)), 'go': (20, (9, 11, 14)[lv - 1]), 'land': (22, (9, 11, 13)[lv - 1]), 'skid': (12, (4.5, 5.5, 7)[lv - 1]), 'wake': (14, (2.8, 4, 5.2)[lv - 1] * (1 if dx else 1.25))}[kind]; back_ = -(dx or .35 * (1 if i % 2 else -1)) * (.9 if kind == 'go' else .35)
                if lv == 3 and kind in ('step', 'land', 'go') and a <= 46: p = {c: v for c, v in printed(a, dx, lv).items() if v}; p and sc.flat(Cell(p), round(X + ex), round(Y + ey))
                if kind == 'wake':
                    if dx and i % 2 == 0 and a < life: [put(cloud(a, lv, size, -.12, i + lv * 7 + s, life, 1.5), ex, ey + s * (4 + lv)) for s in (1, -1)]
                elif a < life and kind == 'land':      # it bursts out to both sides of him and leaves his feet free
                    for s in (1, -1): put(cloud(a, lv, size * .72, s * .75, i + lv * 7 + s, life, 1.3), ex + s * (9 + lv * 2), ey + 1, 0, -2 if dy > 0 else 2)
                elif a < life: put(cloud(a, lv if kind != 'step' or clip != 'walk' else min(lv, 2), size, back_, i + lv * 7, life, 1.7 if kind == 'go' and dx else 1.), ex, ey + 1, 0, 2 if kind == 'skid' or dy < 0 else -2)
                if kind not in ('step', 'wake') or lv > 1 and clip in ('run', 'brake'): a < 16 and put(crumbs(a, i + lv, dx, {'go': 8, 'land': 8, 'skid': 4}.get(kind, 3), lv > 1), ex, ey + 2, 0, 3)
            if CLIPS[clip][0][0] == 'idle' and clip == 'struck':
                h = sum(1 for j in range(t) if T[lv][j][0].m['hang'] > .5); hx, hy = ((24, 15), (27, 17), (29, 14))[lv - 1] if dx else (0, (10, 14, 9)[lv - 1])
                if dx and h:
                    for b in range(0, h, 14):                       # he pants soot
                        a = h - b
                        if a < 24 and a > 2: put(cloud(a, 1, (3, 3.4, 4)[lv - 1], .3 if dx else .1, b + lv, 24), hx, 4, hy + a * .5, 3)
            sc.put(Cell(px, True), x, y, lift=round(k.m['lift']), shadow=False)
    sc._close(); fr = sc.frames[-N:]; os.makedirs(OUT_, exist_ok=True); o = Image.new('RGB', (W_ * N, H_)); [o.paste(f.convert('RGB'), (i * W_, 0)) for i, f in enumerate(fr)]
    pal = Image.new('P', (1, 1)); pal.putpalette([v for c in RGB.values() for v in c[:3]]); o.quantize(palette=pal, dither=0).save(f'{OUT_}/{clip}_{facing}.png'); return f'{clip} {facing}: {N} frames'
def job(a): return film(*a)
if __name__ == '__main__':
    from multiprocessing import get_context
    names = sys.argv[1:] or list(CLIPS); jobs = [(c, f) for c in names for f in FACINGS]
    for line in get_context('fork').Pool(10).imap(job, jobs, 1): print(line)
