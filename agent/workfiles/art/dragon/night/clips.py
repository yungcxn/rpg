"""clips: the Red Lining's moves on real ground, three levels at once, on the stage of the old body's strips (free/crossing.py: same clips, same way, same time), so that both stand side by side: film(clip, facing, coat)
what his feet throw is earth and grass, no fire: fire comes with a weapon. a knuckle that comes down sends blades up, the glide parts the grass under his wing tips, the brake tears a furrow
run: python3 clips.py [<clip>,.. [<facing>,.. [<coat>]]]   -> scratch/dragon/night/moves/<clip>_<facing>_<coat>.png, rows of 60 frames"""
import night, going
from night import *
import crossing as old
from multiprocessing import get_context
OUT_ = f'{ROOT}/agent/scratch/dragon/night/moves'; FACINGS = ('right', 'down', 'up'); W_ = 240
FEET = {'kn': ((8, 0), (10, 0), (11, 0)), 'kf': ((11, -3), (9, -3), (9, -3)), 'hn': ((-3, 0), (-9, 0), (-11, 0)), 'hf': ((2, -3), (-4, -3), (-6, -3))}; SPREAD = {'k': (7, 8, 10), 'h': (3, 3, 4)}
def played(lv, clip, n=None):
    out = []; at = 0.
    for name, part_ in old.CLIPS[clip]:
        M = going.moves(name, lv); N = len(M); idx = [i % N for i in range(n)] if part_ == 0 else range(max(1, round(N * part_)))
        for i in idx: at += M[i].go; out.append((name, i, M[i], at))
    return out
def events(lv, T, facing):
    """(frame, x, y, kind, side) of what lands on the grass, from his middle at the start"""
    out = []; dx, dy = old.WAY[facing]
    for t, (name, i, k, at) in enumerate(T):
        p = T[t - 1][2] if t else k
        for n, P in FEET.items():
            fx, fy = P[lv - 1]; s = -1 if n[1] == 'n' else 1; x = fx + k.m[n][0] if dx else SPREAD[n[0]][lv - 1] * s * (1 if dy > 0 else -1); y = fy if dx else k.m[n][0] * going.DEPTH * dy + (0 if n[0] == 'k' else -4 * dy)
            if t and (p.m[n][1] > .4 >= k.m[n][1] or p.m['lift'] > .5 >= k.m['lift'] and n[0] == 'k') and k.m['lift'] < .5: out.append((t, x + at * dx, y + at * dy, 'step' if n[0] == 'k' else 'foot', s))
        if k.hit in ('go', 'land', 'skid', 'wake'): b = {'go': -10, 'wake': -12}.get(k.hit, 9) * (1 if lv > 1 else .7); out.append((t, (at + b) * dx, (at + b * .5) * dy, k.hit, 1 if t % 2 else -1))
    return out
def blades(age, seed, n, wide, high):
    """grass torn loose: it jumps, tumbles, falls flat and is gone"""
    o = {}
    for j in range(n):
        vx = (j - (n - 1) / 2) * wide / n + .5 * (noise(j, seed) - .5); x, up, lies = fly(age, vx, high * (.75 + .5 * noise(j, seed, 3)), .15)
        if lies < 3: a, b = round(x), -round(up); o[a, b] = 'g'; o[(a, b - 1) if (age + j) % 6 < 3 else (a + 1, b)] = 'g' if j % 3 else 'l'
    return o
def dust(age, size, drift, seed, life, long=1.): return {k: {'r': 'u', 'k': 'w'}.get(c, c) for k, c in old.cloud(age, 1, size, drift, seed, life, long).items()}
def parted(E, t, lv, dx):
    """the glide presses the grass flat: under each wing tip a line of bent blades that stands up again behind him"""
    out = []; reach = (15, 27, 34)[lv - 1]
    for i, x, y, kind, s in E:
        a = t - i
        if kind != 'wake' or not 0 <= a < 12 or i % 2 and a > 7: continue
        for side in (1, -1):
            for j in range(2 if lv == 1 else 3):
                u, v = (x - j * 3, y + side * (5 + lv * 1.5) + j % 2) if dx else (x + side * (reach - j * 3.5), y + j % 2); out.append((round(u), round(v), {(0, 0): 'g', (-1 if dx else side, 0): 'g', (-2 if dx else 2 * side, -1 if a > 6 else 0): 'g'}))
    return out
def shadow(k, lv, side):
    r = (12, 15, 18)[lv - 1] if side else (12, 14, 17)[lv - 1]; up = k.m['lift']; r -= round(min(3, up * .5)); o = {(i, j) for i in range(-r, r + 1) for j in range(-4, 5) if (i / r) ** 2 + (j / 3.4) ** 2 <= 1}; wide = max(k.m['fly'], k.m['open'] * .8)
    if wide > .3:
        w = going.SPAN[lv] * wide * (1 - .35 * abs(min(0, k.m['beat']))); a, b = (r + 5 * w, 3.4 + 3.6 * w) if side else (38 * w, 4.6); o |= {(i, j) for i in range(-44, 45) for j in range(-9, 10) if (i / a) ** 2 + (j / b) ** 2 <= 1}
    return o
def one(job): clip_name, i, lv, facing, coat = job; os.environ['COAT'] = coat; return job[:3], going.drawn(night.load('shroud.l1w'), going.moves(clip_name, lv), i, lv, facing)
def film(clip, facing, coat='violet', pool=None):
    dx, dy = old.WAY[facing]; dark = coat == 'white'; airy = clip == 'skim'; H_ = 180 if airy else 150; on = old.CLIPS[clip][0][1] == 0; far = {'right': W_ + 96, 'down': H_ + 66, 'up': H_ + 72}[facing]; n = round(far / (going.PACE[clip] * 2)) if on else None
    T = {lv: played(lv, clip, n) for lv in (1, 2, 3)}; N = max(len(t) for t in T.values()); [t.extend([t[-1]] * (N - len(t))) for t in T.values()]; E = {lv: events(lv, T[lv], facing) for lv in T}; ahead = {lv: T[lv][-1][3] for lv in T}
    lane = ({1: (0, 50), 2: (0, 108), 3: (0, 170)} if airy else {1: (0, 34), 2: (0, 84), 3: (0, 138)}) if dx else {1: (30, 0), 2: (98, 0), 3: (188, 0)} if airy else {1: (36, 0), 2: (110, 0), 3: (192, 0)}
    def start(lv):
        if on: return (-48, lane[lv][1]) if dx else (lane[lv][0], -8 if dy > 0 else H_ + 62)
        return ((W_ - ahead[lv]) / 2, lane[lv][1]) if dx else (lane[lv][0], H_ / 2 + 22 - ahead[lv] * dy / 2)
    J = sorted({(name, i, lv, facing, coat) for lv in T for name, i, _, _ in T[lv]}); seen = dict((pool or get_context('fork').Pool(10)).imap_unordered(one, J, 4)); sc = Scene(W_, H_, dark, 9); g = 'n' if dark else 'g'; night_ = lambda o: {k: {'g': 'n', 'l': 'g', 'u': 'w'}.get(c, c) for k, c in o.items()} if dark else o
    for t in range(N):
        sc.frame()
        for lv in (1, 2, 3):
            name, i, k, at = T[lv][t]; X, Y = start(lv); x, y = round(X + at * dx), round(Y + at * dy); put = lambda o, ox, oy, z=0: o and sc.put(Cell(night_(o), True), round(X + ox), round(Y + oy), shadow=False, z=z)
            sc.flat(Cell(dict.fromkeys(shadow(k, lv, bool(dx)), g)), x + (-2 if dx else 0), y)
            for u, v, o in parted(E[lv], t, lv, dx): sc.flat(Cell(night_(o)), round(X + u), round(Y + v))
            for e, ex, ey, kind, s in E[lv]:
                a = t - e; big = (.6, .85, 1.15)[lv - 1]; behind = -3                                         # never over him: green on a black body is a hole
                if a < 0 or kind == 'wake': continue
                if kind == 'step':
                    a < 14 and put(blades(a, e + lv, 1 + lv, .9 * big, 1.1 * big), ex, ey + 1, behind)
                    if name in ('run', 'halt', 'skim') or clip in ('run', 'brake'): a < 9 and put(dust(a, 3.1 * big, -.3 * (dx or .3 * s), e + lv, 9), ex - 2 * dx, ey + 1, -2)
                elif kind == 'foot': clip in ('run', 'brake') and a < 8 and put(dust(a, 2.4 * big, -.3 * (dx or .3 * s), e, 8), ex, ey + 1, -2)
                elif kind == 'skid':                      # from the front it leaves both heels, never the middle
                    w = 0 if dx else s * (8 + 3 * lv); a < 11 and put(dust(a, (5 if dx else 3.8) * big, .45 * (dx or s), e + lv, 11), ex + 2 * dx + w, ey + 1, behind); a < 14 and put(blades(a, e, 2, 1.6 * big, 1.2 * big), ex + w, ey + 2, behind)
                else:
                    for q in (1, -1): a < 13 and put(dust(a, 5.6 * big, q * .8, e + q, 13, 1.4), ex + q * (7 + lv * 2), ey + 1, -2)
                    a < 16 and put(blades(a, e, 3 + 2 * lv, 2.6 * big, 1.6 * big), ex, ey + 2, behind)
            sc.put(Cell(seen[name, i, lv], True), x, y, lift=round(k.m['lift']), shadow=False)
    sc._close(); fr = sc.frames[-N:]; os.makedirs(OUT_, exist_ok=True); o = Image.new('RGB', (W_ * min(N, 60), H_ * -(-N // 60))); [o.paste(f.convert('RGB'), (i % 60 * W_, i // 60 * H_)) for i, f in enumerate(fr)]
    pal = Image.new('P', (1, 1)); pal.putpalette([v for c in RGB.values() for v in c[:3]]); o.quantize(palette=pal, dither=0).save(f'{OUT_}/{clip}_{facing}_{coat}.png'); return f'{clip} {facing} {coat}: {N} frames'
if __name__ == '__main__':
    a = sys.argv[1:]; pool = get_context('fork').Pool(10)
    for c in a[0].split(',') if a else old.CLIPS:
        for f in a[1].split(',') if len(a) > 1 else FACINGS: print(film(c, f, a[2] if len(a) > 2 else 'violet', pool))
