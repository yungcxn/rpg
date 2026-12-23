# scene.py: the bride's three clips
import importlib.util, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
from gown import *
spec = importlib.util.spec_from_file_location('man_scene', os.path.join(os.path.dirname(D), 'headless', 'scene.py')); man = importlib.util.module_from_spec(spec); spec.loader.exec_module(man)
track, burst, pool, ease, WOLF = man.track, man.burst, man.pool, man.ease, man.M
TELL = pose(chest=(-1, -17), head=(-1.5, -19), hand=(-8, -31), ang=-18, item='both', far=(6, -11), veil=(-13, -13), face='suck', bend=-1, hip=(-1, -11))
PART = pose(item='both', hand=(7, -14), ang=112)        # the flowers come apart, the blade was in them
MID = pose(item='both', hand=(8, -21), ang=78, far=(6, -12), face='suck', bend=0.6)
COIL = {**TELL, 'chest': (-3, -16.5), 'head': (-4, -18.5), 'hand': (-10, -30), 'ang': -28}
STAB = pose(chest=(6, -16), head=(9, -17), hip=(2, -11), hand=(19, -14), ang=2, item='both', far=(2, -12), veil=(-9, -21), face='suck', hem=(11, -12))
BACK = dict(hip=(4, -10.5), chest=(-3, -16), head=(-10, -18), veil=(-17, -7), far=(6, -15), hand=(8, -25), ang=-48, bend=-1)   # for bent(): hung in the taut train
FOLD = pose(chest=(0, -14), head=(0, -15), hip=(0, -9), hand=(5, -9), far=(6, -10), veil=(-9, -10), hem=(10, -10))
SUNK = pose(chest=(1, -10.5), head=(3, -11), hip=(0, -6), hand=(6, -6), far=(7, -6), veil=(-8, -5), hem=(13, -13))
def glide(ph, **k): s = math.sin(ph * math.pi); return pose(chest=(1.5, -16.5 - abs(s) * 0.8), head=(2, -18 - abs(s) * 0.8), veil=(-10 - s * 0.8, -13.5 - abs(s)), sway=round(s), **k)
def petal(s, f, f0, x, y, gy, seed):    # one dry bloom let go: it turns over as it sinks, and lies a while
    t = f - f0
    if not 0 <= t < 46: return
    h = max(0, (gy - y) - t * 0.75); dx = 3 * math.sin(t * 0.32 + seed) if h > 0 else 3 * math.sin((gy - y) / 0.75 * 0.32 + seed)
    shape = [{(0, 0): 'W', (1, 0): 'W', (0, 1): 's', (1, 1): 's'}, {(0, 0): 'W', (1, 0): 'W', (2, 0): 's'}, {(0, 0): 's', (0, 1): 'W', (1, 1): 'W'}][(t // 4) % 3 if h > 0 else 1]
    if t < 40 or t % 2: s.put(Cell(ink(shape)), x + dx, gy, lift=h, shadow=False)
def idle():
    s = Scene(176, 80); t = Train(48, 60); t.p = [(48, 58), (54, 60), (59, 63), (64, 66), (69, 68), (74, 69)]; u = Train(127, 63); base = list(t.p)
    for f in range(90):
        s.frame(); b = 0.5 - 0.5 * math.cos(f / 45 * math.tau); w = math.sin(f / 45 * math.tau); gust = track([(0, 0.0), (52, 0.0, 'out'), (58, 2.0), (66, 1.0), (72, 1.8), (84, 0.0)], f)
        t.p = [(x + gust * 0.5 * math.sin(i * 1.3 + f * 0.28), y + gust * 0.4 * math.sin(i * 1.7 + f * 0.28)) for i, (x, y) in enumerate(base)]
        her(s, front(round(b), 0, 0, round(gust)), 44, 64, t.cell(44, 62, lift=gust), -2)
        s.put(player('idle', 'right', f // 23), 92, 64)
        u.p = [(127 - 5.2 * i, 63 + gust * 0.4 * math.sin(i * 1.7 + f * 0.28)) for i in range(6)]
        her(s, side(pose(chest=(1, -16.5 - b), head=(1.5 + 0.6 * w, -18 - b), hand=(7, -13 - b), far=(8, -13 - b), veil=(-9 - gust * 1.6, -13 - b - gust * 0.8))), 132, 64, u.cell(132, 63, lift=gust))
        petal(s, f, 34, 50, 48, 66, 1); petal(s, f, 60, 142, 50, 65, 2)
    s.save(__file__, 'idle')
def wolf(s, f, x, y, act, k=0, lift=0):
    s.put(WOLF[act], x + k, y, flip=True, lift=lift)
def swing(f, f0, rest='idle'):          # a blow from f0, eight frames, then he stands
    return player('swing', 'right', min(3, (f - f0) // 2)) if f0 <= f < f0 + 8 else player(rest, 'right', 0)
def special():                          # twice the same picture, the same first blow; only the second blow is missing the second time
    s = Scene(192, 84); GY = 62; T = Train(35, GY); STOP = 98.0; A, B = 28, 118; HIT = A + 21
    PX = [(0, 68.0, 'lin'), (15, STOP), (HIT, STOP, 'out'), (HIT + 4, STOP + 6), (HIT + 22, STOP + 6), (HIT + 30, STOP)]
    BX = [(0, 42.0, 'lin'), (15, STOP - 26), (HIT - 3, STOP - 26, 'whip'), (HIT, STOP - 20), (HIT + 9, STOP - 20), (HIT + 22, STOP - 26)]
    P = pose(); rise = lambda f0: [(f0, P, 'hold'), (f0 + 2, PART, 'in'), (f0 + 5, MID, 'out'), (f0 + 9, TELL)]
    K = rise(A) + [(A + 13, TELL), (A + 17, COIL, 'whip'), (HIT, STAB), (HIT + 9, STAB, 'io'), (HIT + 19, PART, 'hold'), (HIT + 23, P)] + rise(B) + [(B + 13, TELL), (B + 17, COIL), (B + 50, COIL, 'io'), (B + 56, TELL, 'io'), (B + 70, MID, 'io'), (B + 78, PART, 'hold'), (B + 82, P)]
    for f in range(212):
        s.frame(); px, bx = track(PX, f), track(BX, f); T.pull(bx - 5, GY - 1)
        p = glide(f / 5) if f < 15 else track(K, f)
        if B + 14 <= f < B + 54:        # the knife hangs over him and shakes, harder and harder, then no more
            k = (1 if f % 4 < 2 else -1) * (0.6 if f < B + 30 else 1.2); p = {**p, 'hand': (p['hand'][0] + k, p['hand'][1]), 'ang': p['ang'] + 5 * k, 'veil': (p['veil'][0] - k * 0.5, p['veil'][1])}
        her(s, side(p), bx, GY, T.cell(bx, GY - 1))
        for f0, a in ((A + 3, 0), (A + 7, 1), (B + 3, 0), (B + 7, 1)): petal(s, f, f0, STOP - 19 + a * 3, GY - 14, GY + 2, a)
        k = track([(A + 3, 0.0, 'out'), (A + 5, 5.0), (A + 14, 1.0), (HIT - 1, 1.0, 'out'), (HIT + 1, 7.0), (HIT + 20, 0.0), (B + 3, 0.0, 'out'), (B + 5, 5.0), (B + 14, 1.0), (B + 30, 1.0), (B + 60, 7.0)], f)
        wolf(s, f, 134, GY + 1, 'struck' if any(0 <= f - g < 5 for g in (A + 4, HIT - 1, B + 4)) else 'crouch', k)
        for g in (A + 4, HIT - 1, B + 4): burst(s, f, g, 126, GY - 8, 1, 'blood', 5, g % 7, 0.7, GY + 3)
        if HIT <= f < HIT + 22: c = player('flash' if f < HIT + 2 else 'hurt', 'right', 0)
        elif HIT + 22 <= f < HIT + 30: c = player('walk', 'right', -(f // 3))
        elif f < 15: c = player('walk', 'right', f // 3)
        else: c = swing(f, A + 1) if f < A + 12 else swing(f, HIT - 5) if f < B else swing(f, B + 1) if f < B + 12 else player('idle', 'right', f // 20)
        s.put(c, px, GY, z=1)
        for f0 in (A + 3, HIT - 3, B + 3):
            if 0 <= f - f0 < 3: s.put(slash('right', 1 + f - f0), px, GY, z=2, shadow=False)
        burst(s, f, HIT, STOP + 1, GY - 12, 1, 'blood', 7, 21, 0.75, GY + 3)
    s.save(__file__, 'special')
def turned():                           # he stands on her train
    s = Scene(192, 84); GY = 62; T = Train(35, GY); STOP = 98.0; PIN = 47; J, C1, C2 = 70, 86, 97; F = C2 + 11
    PX = [(0, 68.0, 'lin'), (15, STOP), (26, STOP, 'lin'), (40, float(PIN))]
    BX = [(0, 42.0, 'lin'), (15, 72.0), (48, 72.0, 'lin'), (J - 3, 82.0, 'out'), (J, 84.0, 'out'), (J + 3, 76.0)]
    for f in range(160):
        s.frame(); px, bx = track(PX, f), track(BX, f); red = track([(0, 0.0), (C1 + 2, 0.0, 'out'), (C1 + 6, 5.0), (C2 + 2, 5.0, 'out'), (C2 + 6, 10.0), (F + 4, 10.0, 'lin'), (F + 22, 30.0)], f)
        T.pull(bx - 5, GY - 1, pin=(PIN - 4, GY - 1) if 38 <= f < F + 8 else None)
        if f >= F + 14: s.flat(pool(track([(F + 14, 2.0, 'out'), (F + 38, 19.0)], f), 1), bx + 1, GY + 2)
        if J <= f < F - 3:
            jolt = {**BACK, 'chest': (-4, -15), 'head': (-12, -16.5), 'hand': (6, -27), 'veil': (-19, -6)}; first = dict(hip=(1, -11), chest=(1, -17), head=(0, -19), veil=(-8, -14), far=(8, -12), hand=(10, -20), ang=-20, bend=-1)
            sway = {**BACK, 'head': (-9.4, -18.6), 'hand': (9, -24), 'ang': -40}
            p = track([(J, first, 'out'), (J + 3, jolt), (J + 7, BACK), (J + 11, sway), (C1 + 1, BACK, 'out'), (C1 + 3, jolt), (C1 + 8, BACK), (C2 + 1, BACK, 'out'), (C2 + 3, jolt), (C2 + 5, jolt), (F - 3, {**first, 'chest': (0, -15.5), 'head': (-2, -17), 'hand': (9, -16), 'ang': 20})], f)
            s.flat(under(-6, 13), bx, GY); s.put(bent(p, PIN - bx, red), bx, GY, shadow=False)
        else:
            p = glide(f / 5) if f < 15 else glide((f - 48) / 6) if 48 <= f < J else pose() if f < 48 else track([(F - 3, {**FOLD, 'chest': (0.5, -15), 'head': (0, -16.5), 'hip': (0, -10)}), (F, FOLD), (F + 4, FOLD), (F + 20, SUNK)], f)
            her(s, side(p, True, red), bx, GY, T.cell(bx, GY - 1, red=max(0, red - 6) / 22), hi=11 if f < F + 14 else -40)
        if f < 15: c = player('walk', 'right', f // 3)
        elif f < 26: c = player('idle', 'right', 0)
        elif f < 40: c = player('roll', 'left', min(8, int((f - 26) / 14 * 9)))
        else: c = swing(f, C1 - 2) if f < C2 - 3 else swing(f, C2 - 2)
        s.put(c, px, GY + (5 * math.sin((f - 26) / 14 * math.pi) if 26 <= f < 40 else 0) - (2 if f == 40 else 0), z=1, shadow=f < 32)
        for f0 in (C1, C2):
            if 0 <= f - f0 < 3: s.put(slash('right', 1 + f - f0), px, GY, z=2, shadow=False)
            burst(s, f, f0 + 1, bx - 4, GY - 14, 1, 'blood', 5 if f0 == C1 else 7, f0, 0.8, GY + 3)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
