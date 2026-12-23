from rig import *
from fx import *
STEP = ((104, 64), (72, 52), (44, 36), (24, 24), (-999, 16))
def size(d): return next(h for lim, h in STEP if d >= lim)
def swing(keys, f):  # keys (frame, pose, how): the pose at a frame, 'fast' speeds up into it, 'soft' eases both ends
    a = keys[0]
    for b in keys[1:]:
        if f < b[0]:
            t = (f - a[0]) / (b[0] - a[0]); t = t ** 2.5 if b[2] == 'fast' else out(t) if b[2] == 'out' else smooth(t)
            return mix(POSE[a[1]], POSE[b[1]], t)
        a = b
    return dict(POSE[a[1]])
def hang(P, f, n=45, amt=1):  # the head swings on its slack neck, the arms breathe a beat behind
    w = 6.283 * f / n; P = dict(P); P['tl'] += 9 * amt * math.sin(w); x, y = P['hd']; P['hd'] = (x - 1.6 * amt * math.sin(w - .3), y + .8 * amt * math.cos(w))
    for i, q in enumerate(('n1', 'f1', 'n2', 'f2', 'ch')): x, y = P[q]; P[q] = (x, y + .9 * amt * math.sin(w * 2 - .5 * i))
    return P
def blink(f, a, b): return (0 if f % 90 in a else 1, 0 if f % 90 in b else 1)
class Night:  # it stands at x, y; every change of size sheds or drinks its dark
    def __init__(s, x, y, left=True): s.x, s.y, s.left, s.h, s.at, s.old, s.drops = x, y, left, None, -99, None, []
    def show(s, S, f, P, d, eyes=(1, 1), flash=False, hold=None, lift=0):
        h = hold or size(d)
        if s.h and h != s.h and h == 16: s.old, s.at = s.h, f
        elif s.h and h != s.h:
            big = max(h, s.h); k = big / 64; g = -1 if s.left else 1; s.old, s.at, down = s.h, f, h < s.h
            for i, q in enumerate(('n2', 'f2', 'f1', 'n1')[:4 if big > 36 else 2]):
                s.drops.append((f + i % 3, s.x + g * P[q][0] * k, P[q][1] * k, big, down, i))
        s.h = h; n = f - s.at; sag = {0: .55, 1: .5, 2: .28, 3: .12, 4: -.06, 5: -.03}.get(n, 0)
        for t0, x, y, big, down, i in s.drops:  # what it loses falls as black drops and creeps back to its hem
            t = f - t0; T = math.sqrt(-y / .5)
            if t < 0: continue
            if t <= T:
                p = Pen(); yy = y + .5 * t * t; r = 1 + big / 52; p.limb('k', (0, min(yy, -1), r), (0, min(yy, -1) - 1, r), (0, yy - 6 - big / 12, .5)); S.put(p.cell(), x, s.y, shadow=False, z=1)
            elif t < T + 5:
                u = (t - T) / 5; p = Pen(); p.disc('k', 0, 0, (1.6 + big / 20) * (1 - u * .8) + .6, 1.6 * (1 - u) + .5); S.flat(Cell(p.px), x + (s.x - x) * u * u, s.y)
        dk, gl = draw(s.old if n == 0 and s.old else h, P, f * 6.283 / 22.5, eyes, sag, -1 if s.left else 1)
        if flash: dk, gl = dk.recolour({'k': 'r', 'n': 'W'}), gl; dk.glow = True
        put(S, (dk, gl), s.x, s.y, flip=s.left, lift=lift)
def dead():  # thin, on its back, the long arms thrown out, one eye still open
    p = Pen(); p.limb('k', (-6, -3, 1.4), (-12, -9, .9), (-17, -3, .8)); p.limb('k', (-6, -2, 1.2), (-14, -2, .8), (-19, 0, .6))
    p.limb('k', (3, -5, 1.2), (0, -13, .9), (-6, -11, .8), (-9, -8, .6)); p.limb('k', (4, -3, 1.2), (13, -8, .9), (18, -3, .8), (20, 1, .6))
    p.limb('k', (-7, -3, 1.9), (0, -4.5, 2.6), (5, -4, 2)); p.disc('k', 10, -3.4, 4, 3.4); p.limb('n', (-5, -5, .6), (1, -6, .7)); p.dot('n', (8, -6), (9, -6), (10, -6))
    return Cell(p.px), Cell({(9, -4): 'W'}, True)
def special():
    S = Scene(224, 126, night=True, seed=11); N = Night(162, 112); B = Blood(); END = 206
    keys = [(0, 'stand', ''), (12, 'stand', ''), (28, 'up', 'soft'), (74, 'up', ''), (84, 'coil', 'out'), (87, 'whip', 'fast'), (89, 'slam', 'fast'), (104, 'slam', ''), (112, 'stand', 'soft')]
    HIT = (116, 133, 154); px = 10
    for i, h in enumerate(HIT[:2]): B.hit(h, 166 + 4 * i, -9, 112, 1, 5 + i, 3.2 + .5 * i)
    D = HIT[2] + 5; B.hit(HIT[2], 172, -9, 112, 1, 5, 3.6)
    for t, side, n, v, up in ((0, 1, 7, 5.6, 1), (1, -1, 5, 4.6, 1), (5, 1, 4, 4, 1.05), (7, -1, 4, 3.4, 1)): B.hit(D + t, 172 + side * 3, -6, 112, side, n, v, up, 1.5)
    B.pool(D, 170, 109, 84, 34, 5)
    for f in range(END):
        S.frame(); S.put(lit(prop('dark')).recolour(NIGHT), 205, 100)
        # the player: sees it, sets off, runs at it, is patted on the boot, cuts it down, backs out of the blood
        if f < 27: P = me('idle', 'right', f // 12)
        elif f < 91: px = min(10 + 2.1 * (f - 27), 139); P = me('run', 'right', f // 3) if px < 139 else me('idle', 'right')
        elif f < 95: P = me('hurt', 'right'); px = 138
        elif f < 110: P = me('idle', 'right')
        else:
            P = me('idle', 'right')
            for i, h in enumerate(HIT):
                w = 6 if i < 2 else 13
                if h - w <= f < h + 9:
                    k = 0 if f < h - 2 else 1 if f < h else 2 if f < h + (4 if i < 2 else 6) else 3
                    P = me('swing' if i < 2 else 'chop', 'right', k); px = 138 + 3 * i + (2 if k in (1, 2) else -2 if k == 0 else 0)
                    if k: S.put(slash('right', k), px, 112, z=1)
            if f > D + 6: px = 144 - 26 * smooth((f - D - 6) / 22); P = me('walk', 'left', f // 4) if f < D + 28 else me('idle', 'right', f // 12)
            if f > D + 6 and f < D + 28: P = me('walk', 'right', -(f // 4))
        S.put(P, px, 112)
        pose = hang(swing(keys, f), f, 45, .4 if 28 < f < 104 else 1)
        if 28 <= f < 74: pose['nw'] = (pose['nw'][0] + math.sin(f * 1.9), pose['nw'][1]); pose['fw'] = (pose['fw'][0] - math.sin(f * 1.9 + 1), pose['fw'][1])
        if 89 <= f < 98: S.put(dust((f - 89) / 9), 139, 113) if dust((f - 89) / 9) else 0
        hurt = [f - h for h in HIT if 0 <= f - h < 9]
        if hurt: pose = mix(POSE['coil'], pose, smooth(hurt[0] / 9)) if f < HIT[2] else POSE['coil']; N.x = 162 + 3 * sum(f >= h for h in HIT) + (2 if hurt[0] < 2 else 0)
        if f < D: N.show(S, f, pose, N.x - px, (1, 1) if f > 93 else blink(f, (8, 9, 10), (18, 19, 20)), bool(hurt) and hurt[0] < 2, hold=16 if f > 86 else None)
        else:
            a, g = dead(); hop = [5, 7, 6, 3, 0][min(f - D, 4)]; put(S, (a, g), 172, 112, lift=hop, shadow=False)
        B.draw(S, f)
    S.save(__file__, 'special')
def idle():
    S = Scene(176, 100, night=True, seed=5); n = 90
    for f in range(n):
        S.frame()
        for pose, x, left, ph in (('stand', 44, False, 0), ('down', 132, False, 30)):
            P = hang(POSE[pose], f + ph, 90, 1.2); tap = max(0, math.sin((f + ph) * 6.283 / 30)) if (f + ph) % 90 < 45 else 0
            P['na'] -= 16 * tap; a, b = (range(20, 24), range(52, 55)) if left == (pose == 'down') else (range(66, 69), range(12, 16))
            put(S, draw(64, P, f * 6.283 / 22.5, blink(f, a, b), 0, 1), x, 90)
            for t0, q in ((8, 'n2'), (53, 'f2')):  # now and then the dark drops off an elbow
                t = (f + ph - t0) % 90; y = P[q][1] + 6 + .5 * t * t
                if y < 0: p = Pen(); p.limb('k', (0, min(y, -1), 1.7), (0, y - 5 - min(t, 4), .5)); S.put(p.cell(), x + P[q][0], 90, shadow=False, z=1)
                elif y < 60: p = Pen(); w = 4 * (1 - (y - 10) / 60); p.disc('k', 0, 0, max(w, .6), 1.2); S.flat(Cell(p.px), x + P[q][0], 90)
        S.put(me('idle', 'right', f // 23), 88, 92)
    S.save(__file__, 'idle')
def turned():  # two boulders and what gets stuck between them: gap.py draws both
    from gap import Rocks, wedge, burst, shreds, SPLASH
    S = Scene(224, 126, night=True, seed=23); X, GY = 164, 89; N = Night(X, 0); B = Blood(); R = Rocks()
    OUT, BACK, BURST, END = 38, 46, 146, 202; since = {}
    for t, x, y, side, n, v, up in ((0, -4, -50, -1, 7, 5.4, .9), (0, 6, -50, 1, 6, 5, .95), (2, 0, -30, -1, 5, 3, 1.05), (3, 2, -26, 1, 5, 2.8, 1.05), (6, 0, -34, -1, 5, 4, 1), (7, 2, -34, 1, 5, 3.6, 1.1)): B.hit(BURST + t, X + x, y, GY + 16, side, n, v, up, 1.4)
    for f in range(END):
        S.frame()
        # he walks out of the gap with it at his heels, turns round, and does nothing but walk backwards
        if f < OUT: px, py = X, 59 + 52 * f / OUT; P = me('walk', 'down', f // 4)
        elif f < BACK: px, py = X, 111; P = me('idle', 'down' if f < OUT + 3 else 'up' if f < OUT + 6 else 'right')
        else:
            u = min(f - BACK, 78) / 78; w = min(1, u * 1.04); px, py = X - 126 * (w - .03 * math.sin(6.283 * w)), 111 - 4 * smooth(u)
            P = me('walk', 'right', -((f - BACK) // 4)) if u < 1 or BURST + 3 < f < BURST + 14 else me('idle', 'right', f // 14); px -= 8 * smooth((f - BURST - 3) / 11)
        S.put(P, px, py)
        ny = min(GY, 37 + 52 * f / OUT) if f < OUT + 2 else GY; d = math.hypot(px - X, py - ny); h = size(d)
        if h not in since: since[h] = f
        n = f - since[h]
        if h < 36:
            pose = hang(POSE['heel' if h == 16 else 'stand'], f, 24 if f < OUT else 45, .8)
            if f < OUT: g = math.sin(f * .8); pose['n2'] = (pose['n2'][0] + 3 * g, pose['n2'][1]); pose['f2'] = (pose['f2'][0] + 3 * g, pose['f2'][1])
            N.y = ny; N.show(S, f, pose, d, blink(f + 60, (8, 9, 10), (18, 19, 20)), lift=abs(math.sin(f * .8)) * 1.5 if f < OUT else 0)
        elif f < BURST:
            q = f - since.get(64, 999); push = max(0, math.sin(f * .42)) ** 3
            c = skin = wedge(h, n, f, push, max(0, q / (BURST - since[64])) if q > 0 else 0, R); jolt = (f % 2) * 2 - 1 if q > 12 or n < 3 else 0
            S.put(c[0], X + (jolt if h == 64 else 0), GY, shadow=False, z=6); S.put(c[1], X + (jolt if h == 64 else 0), GY, shadow=False, z=7)
        k = f - BURST
        kick = {0: 3, 1: 3, 2: 2, 3: 1}.get(k, 0) + (1 if h == 64 and 0 <= k + 30 < 30 and f % 6 < 2 else 0)
        S.put(R.left, X - kick, GY + 4); S.put(R.right, X + kick, GY + 4)
        if k >= 0:
            c = burst(k, R, skin[0])
            if c: S.put(c, X, GY, shadow=False, z=8)
            for j, side in enumerate(SPLASH(k, R)): S.put(side, X + (kick if j else -kick), GY + 4, shadow=False, z=1)
            for c, x, y, lift in shreds(k): S.put(c, X + x, GY + 14 + y, lift=lift, shadow=False)
            if k > 4: u = min(1, (k - 4) / 9); a, g = dead(); put(S, (a, g), X - 6, GY + 6 + 12 * u, lift=30 * (1 - u * u), shadow=False, z=2)
        B.draw(S, f)
        if k > 0: w = 104 * out((k - 1) / 28); S.flat(pool(w, 5), X - 3 * w / 104, GY + 2 + .14 * w)
    S.save(__file__, 'turned')
def export():  # the key cells of all five sizes, body and light apart, for the build
    out = {}
    for h in SIZE:
        for q in POSE: a, b = draw(h, q); out[f'{q}{h}'], out[f'{q}{h}_eyes'] = a, b
    from gap import Rocks, wedge
    R = Rocks(); out['stone_left'], out['stone_right'] = R.left, R.right
    for h in (36, 52, 64): out[f'stuck{h}'], out[f'stuck{h}_eyes'] = wedge(h, 9, 0, 0, 0, R)
    out['torn64'], out['torn64_eyes'] = wedge(64, 40, 0, 1, 1, R)
    out['dead'], out['dead_eye'] = dead(); write(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), out)
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned', 'export'): globals()[n]()
