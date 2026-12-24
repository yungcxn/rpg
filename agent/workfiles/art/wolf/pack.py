# pack.py: the Pack, the werewolf's eighth weapon: wolves in the grass, never seen whole. a the ring, b heel, c the oldest (scratch/wolf/brief.txt)
import hashlib, os, pickle
from scene import *
import sdf
from sdf import Body
HOLD = os.path.join(ROOT, 'agent/scratch/wolf/pack/drawn'); os.makedirs(HOLD, exist_ok=True)
# ---- one of them, a wolf in 3d as he is one: seen from the side it faces, coat by level. drawn once, kept on disk
COAT = {1: dict(back='kkwu', body='kwuu', mane='kwwu', leg='kwwu', face='kwuuo', muz='kwuu', ear='kwu', tail='kwwu'), 2: dict(back='kknb', body='kknn', mane='knnb', leg='kknn', face='knnb', muz='nnby', ear='kknb', tail='kknb'), 3: dict(back='kkknp', body='kkkn', mane='kkknp', leg='kkkn', face='kkknp', muz='nbyyW', ear='kkkp', tail='kkkp')}
SIZE = {1: 1.0, 2: 1.0, 3: 1.08}
#        fore near, far (fwd, up), hind near, far, chest up, hip up, stretch
RUNS = [((11, 4), (9.5, 5), (-12, 4), (-11, 5.5), 1.4, 1.0, 1.6), ((8, 0), (10, 1.5), (-10, 6), (-11.5, 5), .4, 1.4, .8), ((3, 0), (6, 0), (-3, 5), (-6, 6), 0, 1.6, -.6),
        ((-1, 2), (1.5, .5), (2, 2), (0, 3), .4, 1.0, -1.8), ((2, 6), (0, 5), (1, 0), (3, 0), 1.6, 0, -1.4), ((7, 7), (5, 7), (-6, 0), (-4, 0), 2.4, 0, .6)]
STANDS = [((6, 0), (2.5, 0), (-7, 0), (-3.5, 0), 0, 0, 0), ((4, 0), (5, 1.6), (-5, 0), (-6, 1.6), .3, .2, 0), ((2, 0), (6.5, 0), (-3, 0), (-7.5, 0), 0, 0, 0), ((4.5, 1.6), (4, 0), (-6, 1.6), (-5, 0), .3, .2, 0)]
def hound_(B, lv, how, i, jaw, low, S):
    """one wolf into B: how run, stand or leap; jaw 0..1; low -1..1: how far its head hangs, below 0 it looks up"""
    fn, ff, hn, hf, cu, hu, st = RUNS[i % 6] if how == 'run' else ((13, 10), (10, 5), (-13, 3), (-11, .5), 3, 0, 2.4) if how == 'leap' else STANDS[i % 4]
    q = lambda x, y, z: (x * S, y * S, z * S); down = max(0, low); up = max(0, -low); cz, hz = 11.6 + cu - down * 2.0, 10.9 + hu - down * .6; cy, hy = 4.2 + st * .5, -5.4 - st * .5; shag = (.5, 1.1, 1.7)[lv - 1]; T = lambda a, w, n, r, m, g, k=.8: B.tuft(q(*a), w, n * S, r * S, m, g, k * S)
    B.ell(q(0, cy, cz - .5), q(3.0, 4.3, 4.8), 'body', 'b', 1.6 * S).ell(q(0, cy - 1.2, cz + 2.0), q(2.5, 3.0, 3.0), 'back', 'b', 1.4 * S).cap(q(0, cy - 2, cz + .7), q(0, hy + 1, hz + .9), 2.6 * S, 2.0 * S, 'back', 'b', 1.4 * S).ell(q(0, hy, hz), q(2.6, 2.9, 3.3), 'body', 'b', 1.6 * S)
    for j in range(4): y = lerp(cy - .5, hy + 1.5, j / 3); T((0, y, lerp(cz + 3.8, hz + 2.0, j / 3)), (0, -1, .55), 2.2 + shag * (1.7 - j * .4), 1.3, 'back', 'b')          # hackles, high over the shoulder, gone at the hip
    for s in (-1, 1): T((s * 1.4, cy + .8, cz - 3.4), (s * .2, -.5, -1), 1.8 + shag * .8, 1.2, 'body', 'b'); T((s * 1.6, cy - 3.6, cz - 2.6), (s * .1, -1, -.8), 1.4 + shag * .5, .9, 'body', 'b')       # the chest hangs in points, the belly is drawn up
    for s, (f, u), (h, v) in ((-1, fn, hn), (1, ff, hf)):
        a, k = V(*q(s * 1.9, cy + .2, cz - 1.8)), V(*q(s * 1.9, f, u + .7)); d = np.linalg.norm(k - a); k = a + (k - a) * min(1, 12.4 * S / d); e = beast.ik(a, k, 6.0 * S, 6.6 * S, (0, -1, 0)); B.cap(a, e, 1.75 * S, 1.0 * S, 'leg', f'f{s}').cap(e, k, .85 * S, .6 * S, 'leg', f'f{s}').cap(k, k + V(0, 1.3, -.2) * S, .7 * S, .65 * S, 'leg', f'f{s}')
        a, k = V(*q(s * 1.8, hy - .3, hz - .8)), V(*q(s * 1.8, h, v + .7)); d = np.linalg.norm(k - a); hock = k + V(0, -2.2 * min(1, d / 8 / S), 3.4) * S; e = beast.ik(a, hock, 4.4 * S, 4.6 * S, (0, 1, .2)); B.cap(a, e, 2.3 * S, 1.3 * S, 'leg', f'h{s}').cap(e, hock, 1.1 * S, .75 * S, 'leg', f'h{s}').cap(hock, k, .75 * S, .6 * S, 'leg', f'h{s}').cap(k, k + V(0, 1.3, -.2) * S, .7 * S, .65 * S, 'leg', f'h{s}')
    if how == 'stand': t = [(hy - 2.4, hz + 1.4), (hy - 5.8, hz + .2), (hy - 8.0, hz - 3.4)]; w = (0, -.5, -1)     # the tail hangs, thick in the middle; it streams when they run
    else: r = math.sin(i * 1.05) * .8 if how == 'run' else 1; t = [(hy - 2.2, hz + 1.4), (hy - 5.2, hz + 1.6 + r), (hy - 8.6, hz + .8 + r * 2)]; w = (0, -1, .1 + .25 * r)
    for (y0, z0), (y1, z1), r0, r1 in zip(t, t[1:], (1.0, 1.5 + .25 * shag), (1.5 + .25 * shag, 1.3)): B.cap(q(0, y0, z0), q(0, y1, z1), r0 * S, r1 * S, 'tail', 't')
    T((0, *t[2]), w, 3.2, 1.4, 'tail', 't')
    reach = {'run': (6.6, 2.6), 'leap': (7.4, 2.0)}.get(how, (5.6, 4.6)); hc = V(*q(0, cy + reach[0] + down * 1.2 - up * .8 + jaw * .8, cz + reach[1] - down * 6.0 + up * 1.8))
    B.cap(q(0, cy + .8, cz + 1.2), hc - V(0, 1.6, .6) * S, 3.0 * S, 2.3 * S, 'mane', 'n', 1.2 * S)
    n0, n1 = V(*q(0, cy + .2, cz + 3)), hc + V(0, -1.6, 1.2) * S
    for j in range(3): a = n0 + (n1 - n0) * (j / 2.4); B.tuft(tuple(a), (0, -1, .7), (2.4 + shag * 1.3) * S, 1.25 * S, 'mane', 'n', .6 * S); [B.tuft(tuple(a + V(s * 1.7, 0, -2.4) * S), (s * .6, -1, -.5), (1.9 + shag) * S, 1.2 * S, 'mane', 'n', .6 * S) for s in (-1, 1)]
    headed(B, hc, S * (1.24, 1.26, 1.26)[lv - 1] * (1.4 if how == 'leap' and jaw > .2 else 1), jaw, 12 * down - 6 * up + (-12 if jaw > .5 else 6), lv); return hc
def headed(B, c, S, jaw, pitch, lv):                 # wedge of a head, tall ears; open, the upper jaw goes up with the skull and the lower one drops, both with their gum
    h = beast.model.Head(tuple(c), pitch); A = lambda x, f, u: h.at(x * S, f * S, u * S); G = 'h'; j = jaw
    J = lambda x, f, u: (lambda a: A(x, .4 + (f - .4) * math.cos(a) + u * math.sin(a), -1.1 - (f - .4) * math.sin(a) + u * math.cos(a)))(math.radians(4 + 58 * j)); K = lambda x, f, u: A(x, f, u + j * max(0, f) * .2)
    B.cap(A(0, -.7, .2), A(0, .7, .3), 2.3 * S, 2.0 * S, 'face', G, .8 * S).cap(K(0, 1.4, .1), K(0, 4.5, -.4), 1.3 * S, .85 * S, 'muz', G, .7 * S).cap(J(0, .6, -.3), J(0, 3.9, -.1), .95 * S, .6 * S, 'muz', 'j', .3 * S)
    if j > .15: B.cap(A(0, 1.0, -.9 - j * .4), A(0, 2.4, -.9 - j * 1.3), .9 * S, .75 * S, 'maw', 'j', .2)
    for s in (-1, 1):
        B.tuft(A(s * 1.25, -.7, 1.4), h.x * s * .3 + h.u - h.f * (.25 + j * .6), (3.5 + .35 * lv) * S, 1.15 * S, 'ear', G, .3)
        B.tuft(A(s * 1.6, -.4, -.8), h.x * s * .7 - h.u * .8 - h.f * .9, (2.0 + lv * .5) * S, 1.2 * S, 'mane', G, .5)
    B.eyes = [V(*A(s * 1.3, 1.55, .85)) for s in (-1, 1)]; B.nose = V(*K(0, 5.2, .1)); B.bite = V(*A(0, 3.6, -1.1 - j * .8)); B.up = [V(*K(s * .75, f, -1.2)) for f in (4.6, 3.4, 2.3) for s in (-1, 1)]; B.low = [V(*J(s * .55, f, .45)) for f in (3.9, 2.9, 1.9) for s in (-1, 1)]
def paint3(B, yaw, table, hair=0):                           # as beast.cell_ does it: tones by light, one stray px taken back, ink where it steps in depth
    cells = beast.render(B, yaw); px, dep, grp = {}, {}, {}
    for (x, y), (v, m, g, t, q) in cells.items(): ramp = table[B.p[m][5]]; n = len(ramp); q = (x - beast.FX, y - beast.FY); v += (soft(q[0] * 1.1 + q[1] * 1.6, q[1] * .55 - q[0] * .3, 9) - .5) * hair * (B.p[m][5] in ('mane', 'face', 'back')); px[q] = ramp[min(n - 1, sum(v > (j + 1) / n * .82 for j in range(n - 1)))]; dep[q] = t; grp[q] = g
    px = {q: (c if len(nb := [px[u] for a, b in beast.N8 if (u := (q[0] + a, q[1] + b)) in px and grp[u] == grp[q]]) == 0 or nb.count(c) > 1 else max(sorted(set(nb)), key=nb.count)) for q, c in px.items()}; o = dict(px)
    for (x, y) in px:
        for a, b in beast.N4:
            q = (x + a, y + b)
            if q not in px: o[q] = 'k'
            elif dep[q] - dep[x, y] > (2.4 if grp[q] != grp[x, y] else 4): o[x, y] = 'k'
    return o, dep
def hound__(lv, yaw, how, i, jaw, low, big):
    B = Body(); S = SIZE[lv] * big / 100; hound_(B, lv, how, i, jaw, low, S); px, dep = paint3(B, yaw, {**COAT[lv], 'maw': 'wrr'}); at = lambda p: beast.screen(p, yaw); see = lambda p, m=1.6: (lambda a: dep.get((math.floor(a[0]), math.floor(a[1])), -99) < a[2] + m)(at(p)); eyes = []; f = 1 if yaw < 180 else -1; side = yaw % 180 > 0
    if jaw > .15:                                    # teeth: the long ones two px, white with a shaded root, only where the mouth is seen
        near = (0 if math.sin(math.radians(yaw)) < 0 else 1); wide = jaw > .5
        for k, p in enumerate(B.up + B.low):
            x, y, z = at(p); x, y = math.floor(x), math.floor(y); d = 1 if k < 6 else -1; row = k % 6 // 2
            if yaw in (135, 180, 225) or side and k % 2 != near or not side and row or row == 1 and not wide: continue
            for m in range((3 if wide else 2) if row == 0 else 2 if wide and k < 6 and row == 2 else 1): px[x - (0 if row or m < 2 else f * side), y + m * d] = 'W'
    for k, e in enumerate(B.eyes):
        x, y, z = at(e); x, y = math.floor(x), math.floor(y)
        if yaw in (135, 180, 225) or not (yaw == 0 or see(e, .9 * S)): continue
        eyes.append((x, y)); px[x, y] = 's'; a = f if side else (1 if x >= 0 else -1); px[x, y - 1] = 'k'; px[x + a, y - 1] = 'k' if side else px.get((x + a, y - 1), 'k'); px[x + (a if not side else -a), y] = 's' if lv == 3 else 'k'
    if lv == 3 and not jaw and side and eyes:        # an old scar over the near side of the skull
        x, y = eyes[0]; [px.__setitem__(q, 'y') for q in ((x - f, y - 2), (x - 2 * f, y - 3), (x, y + 1)) if q in px]
    n = at(B.nose); return px, eyes, (round(n[0]), round(n[1])), (round(at(B.bite)[0]), round(at(B.bite)[1]))
# ---- how a drawing is kept
import numpy as np
def kept_(name, *a):                                 # the drawing itself, from disk if it was made by the same lines
    f = f'{HOLD}/{name}_{"_".join(str(q) for q in a)}_{MARKS[name]}.pkl'
    if os.path.exists(f):
        try: return pickle.load(open(f, 'rb'))
        except Exception: pass
    out = {'hound': hound__}.get(name, None) or globals()[name + '__']; out = out(*a); g = f'{f}.{os.getpid()}'; pickle.dump(out, open(g, 'wb')); os.replace(g, f); return out
SRC = open(__file__, 'rb').read(); MARKS = {'hound': SRC.split(b'# ---- one of them')[1].split(b'# ---- how a drawing is kept')[0], 'elder': SRC.split(b'# ---- the oldest: the same')[1].split(b'# ---- end of the wolf')[0]}; MARKS = {k: hashlib.md5(v).hexdigest()[:8] for k, v in MARKS.items()}
@functools.lru_cache(maxsize=None)
def hound(lv, yaw, how='run', i=0, jaw=0, low=0, big=100): return kept_('hound', lv, yaw, how, i % 6 if how == 'run' else i % 4 if how == 'stand' else 0, jaw, low, big)
def facing(dx, dy): return round(math.degrees(math.atan2(dx, dy)) % 360 / 45) * 45 % 360
# ---- the oldest: the same blood at his own size and more, only ever the fore part. jaw 0..1, S its size, pitch of the head
def elder_(B, lv, jaw, pitch, S):
    h = beast.model.Head((0, 0, 0), pitch, 0); A = lambda x, f, u: h.at(x * S, f * S, u * S); G = 'h'; D = lambda x, f, u: h.x * x + h.f * f + h.u * u; shag = (.8, 1.1, 1.5)[lv - 1]; j = jaw
    J = lambda x, f, u: (lambda a: A(x, .6 + (f - .6) * math.cos(a) + u * math.sin(a), -1.0 - (f - .6) * math.sin(a) + u * math.cos(a)))(math.radians(8 + 52 * j)); up = j * .5
    B.ell(A(0, -.3, .3 + up * .3), (2.35 * S, 2.5 * S, 2.2 * S), 'face', G, 1.0 * S, pitch=pitch).cap(A(0, 1.4, .35 + up), A(0, 5.2, -.2 + up * 1.7), 1.35 * S, .85 * S, 'face', G, .8 * S).cap(A(0, 2.2, -.35 + up), A(0, 5.1, -.7 + up * 1.7), 1.25 * S, .85 * S, 'muz', G, .5 * S)
    B.cap(A(0, 5.7, .25 + up * 1.8), A(0, 6.0, .1 + up * 1.8), .62 * S, .5 * S, 'nose', G, .1)
    B.cap(J(0, .4, -.3), J(0, 4.3, -.2), 1.15 * S, .62 * S, 'jaw', 'j', .4 * S)
    if j > .1: B.cap(A(0, .6, -.7), J(0, 3.4, .35), .95 * S, .5 * S, 'maw', 'm', .2).cap(J(0, .8, .55), J(0, 3.9, .75 + j * .3), .55 * S, .4 * S, 'tongue', 'm2', .2)
    for s in (-1, 1):
        B.cap(A(s * .75, 2.35, 1.0 + up * .4), A(s * 1.75, .9, 1.35 + up * .3), .5 * S, .5 * S, 'brow', G, .4 * S)
        B.tuft(A(s * 1.45, -.9, 1.6), D(s * .35, -.55 - j * .6, 1), 3.5 * S, 1.05 * S, 'ear', G, .3 * S)
        for k, (f, u, l) in enumerate(((.4, -.9, 1.7), (-.6, -.4, 2.2), (-.9, .7, 2.0))): B.tuft(A(s * 1.9, f, u), D(s * .75, -.9, -.5 + k * .35), l * shag * S, .95 * S, 'mane', G, .5 * S)
        for f, l in ((4.8, 1.7), (3.5, 1.0), (2.4, .7)): p = V(*A(s * (.62 + (5 - f) * .12), f, -1.05 + up * (.75 + f * .2))); B.cap(p, p + D(0, -.12, -1) * l * S, .34 * S, .07 * S, 'tooth', 't')
        for f, l in ((4.0, 1.25), (2.6, .6)): p = V(*J(s * (.45 + (4.5 - f) * .12), f, .4)); B.cap(p, p + (V(*J(0, f, 1)) - V(*J(0, f, 0))) / S * l * S, .3 * S, .07 * S, 'tooth', 't')
    for k in range(5):
        a = k / 4
        for s in (-1, 0, 1): B.tuft(A(s * 1.7, -1.6 - a * 5.2, 1.7 - a * .3 - abs(s) * .9), D(s * .5, -1, .8 - a * .3), (3.1 - .7 * abs(s)) * shag * S, 1.05 * S, 'mane', G, .5 * S)
    B.cap(A(0, -1.4, -.2), A(0, -7.5, -1.9), 2.1 * S, 2.7 * S, 'mane', G, 1.6 * S)
    for k in range(4):
        for s in (-1, 1): B.tuft(A(s * 1.6, -1.9 - k * 1.5, -1.4 - k * .25), D(s * .4, -.75, -1), 2.0 * shag * S, 1.1 * S, 'mane', G, .5 * S)
    B.eyes = [V(*A(s * 1.42, 1.62, .78 + up * .35)) for s in (-1, 1)]; B.scar = [[V(*A(s * (1.55 + q * .3), 2.4 - q * 2.2, 1.9 - q * 1.1 + up * .35)) for q in (0, .2, .4, .6, .8, 1)] for s in (-1, 1)]; B.nose = V(*A(0, 6, .1 + up)); B.grip = V(*A(0, 3.6, -1.2 - j * .9))
ELD = {1: dict(face='kwuu', muz='wwuy', jaw='kwu', brow='kwu', ear='kwwu', mane='kkwu', nose='kk', maw='kwr', tongue='wrr', tooth='WW'), 2: dict(face='kknb', muz='nnby', jaw='kkn', brow='kkn', ear='kkn', mane='kknb', nose='kk', maw='kwr', tongue='wrr', tooth='WW'),
       3: dict(face='kkkknp', muz='kkkkny', jaw='kkkn', brow='kkkp', ear='kkkn', mane='kkkkknp', nose='kk', maw='kww', tongue='wwr', tooth='WW')}
ELS = {1: 2.6, 2: 3.2, 3: 4.2}
def elder__(lv, yaw, jaw, pitch, big):
    """-> px round the middle of the skull, eyes, nose, the place between the teeth"""
    B = Body(); S = ELS[lv] * big / 100; elder_(B, lv, jaw / 4, pitch, S); px, dep = paint3(B, yaw, ELD[lv], .55); oy = beast.FY; at = lambda p: beast.screen(p, yaw); fl = lambda p: tuple(math.floor(q) for q in at(p)[:2]); eyes = []
    for e in B.eyes:
        x, y, z = at(e); x, y = math.floor(x), math.floor(y)
        if dep.get((x, y), -99) > z + 1.6 * S: continue
        w = max(1, round(S * .85)); a = 1 if (e[0] * math.cos(math.radians(yaw)) + .7 * math.sin(math.radians(yaw))) > 0 else -1; eyes.append((x, y))
        for q in range(-w, w + 1):
            for r in range(-1, 2 if S > 2 else 1): px[x + q, y + r] = 'k'
        for q in range(-w + 1, w): px[x + q, y] = 's'
        px[x + a * (w - 1), y] = 'W' if S > 2 else 's'
        if S > 3: [px.__setitem__((x + q * a, y + 1), 'o') for q in range(0, w)]; px[x, y] = 'k'
    if lv == 3:
        for s, line in enumerate(B.scar):
            P_ = [at(p) for p in line]
            for (a, b, z), (c, d, _) in zip(P_, P_[1:]):
                for m in range(5):
                    q = math.floor(lerp(a, c, m / 5)), math.floor(lerp(b, d, m / 5))
                    if q in px and dep.get(q, -99) < z + 2.2 * S and px[q] != 's': px[q] = 'W'
    return px, eyes, fl(B.nose), fl(B.grip)
@functools.lru_cache(maxsize=None)
def elder(lv, yaw, jaw=0, pitch=0, big=100): return kept_('elder', lv, yaw, round(jaw * 4), round(pitch / 5) * 5, round(big / 5) * 5)
# ---- end of the wolf
# ---- what one of them is on the stage: a back in the grass, eyes, prints; whole only for the blink of a leap
TONE = {1: 'uwk', 2: 'bnk', 3: 'pkk'}; CLAWS = {1: 'Wyu', 2: 'Wyb', 3: 'WyE'}; CLAWS[3] = 'Wyp'
NOW3 = ('g', 'l', 'g', 'g', 'l'); BL = lambda x, s=0: 2 + round(4.4 * noise2(x, 7, s) ** 1.3)
def blades(px, x0, x1, wx, lean, t, tall=1.0, lv=1):  # the grass stands before it: blades of two greens, bent the way it was pushed; under the third level's feet it withers
    for x in range(x0, x1 + 1):
        w = round(wx) + x; h = max(1, round(BL(w) * tall * min(1, .35 + .22 * min(x - x0, x1 - x)))); c = NOW3[w * 7 % 5]
        if noise2(w, 3) < (.16, .22, .3)[lv - 1]: continue
        for i in range(h + 1): q = (x - round(lean * (i / 4) ** 1.4 + (math.sin(t * .12 + w * .6) * .5 if i > 3 else 0)), 1 - i); px[q] = 'g' if i == h and c == 'l' else c
class Hound(Act):
    """me: x, y and lift are moved from outside; it finds its own way of running from that. sink: px of it the grass hides. how None: runs or lies by itself"""
    def __init__(s, c, x, y, lv, n=0, f=1):
        super().__init__(c, {}, x, y, 'right'); s.lv, s.n = lv, n; s.big = (100, (108, 100, 100), (112, 98, 104, 98, 104, 98, 98))[lv - 1]; s.big = s.big[n % len(s.big)] if lv > 1 else 100; s.lx, s.ly = x, y; s.yaw = 90 if f > 0 else 270; s.ph = n * 1.7; s.sink = s.rest = (6, 6, 6)[lv - 1]; s.how = None; s.jaw = 0; s.slot = None; s.v = 0; s.vx = s.vy = 0; s.look = None; s.streak = 0; s.wake = 1; s.on = 0; s.alert = 0; s.blink = 0; s.solid = False
        s.eyes = False; s.bit = -99; s.deep = (0, 0, 0, 4, 0, 4, 5)[n % 7] if lv == 3 else 0; c.acts.append(s); c.pack.append(s)
    def heel(s):
        m = s.c.me; a, b = s.slot
        if m.dir in ('up', 'down'): f = 1 if m.dir == 'down' else -1; tx, ty = m.x + b * 1.7 * f, m.y + a * .62 * f
        else: tx, ty = m.x + a * m.f, m.y + b
        d = math.hypot(tx - s.x, ty - s.y)
        if d > (2 if s.v > .4 else 6): v = min(d, max(1.1, min(5.6, d * .13 + .6))); v = s.v + max(-.7, min(.7, v - s.v)); s.x += (tx - s.x) / d * v; s.y += (ty - s.y) / d * v
    def tick(s):
        s.flash -= 1
        if s.slot: s.heel()
        vx, vy = s.x - s.lx, s.y - s.ly; s.lx, s.ly = s.x, s.y; v = math.hypot(vx, vy); s.vx, s.vy = vx, vy; s.v = v; s.on = s.on + 1 if v > .4 else 0
        if v > .35: s.yaw = facing(vx, vy * 1.25); s.ph += max(.24, min(.85, v * .14)); s.ph += 0
        elif s.look: a = facing(s.look[0] - s.x, (s.look[1] - s.y) * .7); s.yaw = a if a % 180 else (90 if s.look[0] > s.x else 270)
        elif s.yaw % 180 == 0: s.yaw = 90 if s.c.me.f > 0 else 270
        want = 0 if s.how == 'leap' else s.rest + s.deep + (.6 if v > .4 else 0) - (1.5 if s.alert > 0 else 0); s.alert -= 1; s.sink += (want - s.sink) * (.7 if want < s.sink else .3)
        if v > .8 and s.wake and s.how != 'leap':
            if s.c.t % 2 == s.n % 2: s.c.wake_(s.x - vx, s.y, s.lv, vx, vy, v)
            if (s.c.t + s.n * 3) % (7, 7, 11)[s.lv - 1] == 0: s.c.shed(s.lv, s.x - vx * 2, s.y, 7, -vx * .12)
        elif s.lv > 1 and (s.c.t + s.n * 13) % 34 == 0 and v < .4: x, y = s.nose(); s.c.plume(x, s.y, max(1, y), .4, 1 if s.yaw < 180 else -1)
    def mouth(s): q = s.pic()[3]; return s.x + q[0], s.lift - q[1] - round(s.sink)      # x and height of the place between its teeth
    def nose(s): q = s.pic()[2]; return s.x + q[0], s.lift - q[1] - s.sink
    def pic(s):
        if s.c.t - s.bit < 5: return hound(s.lv, s.yaw, 'leap', 0, .25, 0, s.big)          # shut on it
        if s.how: return hound(s.lv, s.yaw, s.how, 0, s.jaw, 0, s.big)
        if s.v > 1.4: return hound(s.lv, s.yaw, 'run', int(s.ph) % 6, s.jaw, 0, s.big)
        if s.v > .35: return hound(s.lv, s.yaw, 'stand', int(s.ph * 1.2) % 4, s.jaw, .5, s.big)
        t = (s.c.t + s.n * 41) % 120; return hound(s.lv, s.yaw, 'stand', 0, s.jaw, -.7 if s.alert > 0 or t < 50 else -.3 if t < 56 or t > 114 else 0, s.big)
    def cell(s):
        q, eyes, _, _ = s.pic(); k = round(s.sink); air = s.how == 'leap' or s.lift > 1; w0 = round(s.x); px = {(x, y + k): c for (x, y), c in q.items() if y + k <= (round(s.lift) if air else -round(3.4 * noise2((w0 + x) // 2, 11)))}      # the grass eats its lower edge unevenly
        if (s.c.t + s.n * 29) % 97 < 3 and s.v < .4: [px.pop((x, y + k), 0) and px.__setitem__((x, y + k), 'k') for x, y in eyes]
        if s.eyes: near_ = {(x + a, y + k + b) for x, y in eyes for a in (-2, -1, 0, 1, 2) for b in (-1, 0, 1)}; px = {q: c for q, c in px.items() if q in near_}
        if not px: return Cell({(0, 0): 'g'})
        x0, x1 = min(x for x, _ in px), max(x for x, _ in px)
        if s.streak > 0 and s.v > 2.5: px = {**s.torn(px), **px}
        if s.lv == 3 and not air and s.v > .8: px = {**s.fray(px, x0, x1), **px}
        if s.how != 'leap' or s.lift < 2: blades(px, x0 - 3, x1 + 3, s.x, max(-3, min(3, s.vx * .7)), s.c.t, 1.15 if s.sink > 3 else .6, s.lv)
        return Cell(px, True)
    def fray(s, px, x0, x1):                         # the last level runs torn: its dark licks up out of the ground behind it, never a floor under it
        o = {}; t = s.c.t; f = 1 if s.vx >= 0 else -1; m = (x0 + x1) // 2
        for x in range(x0 - 7, x1 + 8):
            if (x - m) * f > 3: continue
            w = round(s.x) + x; h = (soft(w * .8 + t * .35 * f, s.n * 9 + t * .3, 3) - .5) * 15
            for i in range(round(h)): o[x + round(i * -.7 * f), -i - 1] = 'p' if i > h - 2 and noise2(w, i) > .4 else 'k'
        return o
    def torn(s, px):                                 # it smears along its own way: rows of its coat drawn out behind it, each as long as it likes
        o = {}; L = s.streak * (5, 8, 12)[s.lv - 1]; T = TONE[s.lv]; w = s.v or 1; ux, uy = -s.vx / w, -s.vy / w; edge = {}
        for (x, y) in px: a = round((x * -uy + y * ux) / 2.2); d = x * ux + y * uy; edge[a] = max(edge.get(a, -99), d)
        for a, d in edge.items():                    # locks, not lines: thick at the coat, run out to a point, sagging
            n = L * (noise2(a, s.c.t // 2, s.n) - .3) * 1.5 * (1 if abs(ux) > .6 else .35); A = a * 2.2
            for i in range(-1, round(n)):
                for e in range(-1, 2):
                    if abs(e) > 1.5 * (1 - i / n): continue
                    q = (round((d + i) * ux - (A + e) * uy), round((d + i) * uy + (A + e) * ux + (i / 5) ** 2 * .5)); o.setdefault(q, T[min(2, int(max(0, i) / n * 2.4))]) if q[1] <= max(0, round(s.lift)) else None
        return o
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = (9, 11, 14)[s.lv - 1]
        if s.lift > 1: sc.flat(Cell({(x, y): 'g' for x in range(-r, r + 1) for y in range(-2, 3) if (x / r) ** 2 + (y / 2.5) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v not in 'kgl' else v for q, v in c.px.items()}, True)
        sc.put(c, s.x, s.y, lift=s.lift, shadow=False, z=s.z + (9 if s.c.t - s.bit < 5 else 0))
def rip(c, x, y, up, lv, way=1, size=1.0):           # what the teeth tear loose: slivers thrown along the pull, each level its own. they fly on, thin and break
    t0 = c.t; seed = random.randrange(99); n = (3, 3, 4)[lv - 1]; fan = (20, 30, 44)[lv - 1]; tone = ('WWou', 'WWyb', 'WWpk')[lv - 1]; S = [(-(j - (n - 1) / 2) / max(1, (n - 1) / 2) * fan + (noise2(j, seed) - .5) * 16 - 16, (6 + 1.6 * lv) * size * (.55 + .6 * noise2(j, seed, 2)), .8 + .3 * lv * noise2(j, seed, 4)) for j in range(n)]
    def d(sc, t):
        k = t - t0
        if k >= 5: return
        px = {}
        for a, L, w in S:
            a = math.radians(a); L *= (.7, 1, 1, .75, .45)[k]; r0 = 1 + (0, 3, 6, 9, 11)[k] * (.7 + .12 * lv)
            for i in range(round(L * 2)):
                q = i / 2 / L; h = w * math.sin((q * .85 + .1) * math.pi) * (1, 1, .85, .6, .4)[k]; b = q * q * L * .22
                for e in range(-round(h), round(h) + 1): px[round(way * (math.cos(a) * (r0 + i / 2) - math.sin(a) * e)), round(math.sin(a) * (r0 + i / 2) + math.cos(a) * e + b)] = tone[min(3, k // 2 + (q < .35) + (e > 0 and lv > 1))]
        sc.put(Cell(ink(px) if k < 4 else px, True), x, y + 3, lift=up, shadow=False, z=8)
    c.each.append(d); c.burst('bone', x, y + 1, up, 1 + lv, 2.2, 0 if way > 0 else 180, 70, lift=1.6, shape='shard', rest=14, streak=0, life=16)
class Mob(Foe):                                      # the shared foe; a blow rocks it, and it keeps 17 px of its own
    lv = 0; low = 0
    def hit(s, vx=1.5, vy=0, *a, **k):
        super().hit(vx, vy, *a, **k)
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .04)); s.sq = .9
    def tick(s):
        super().tick(); s.lean += s.lv
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and s.c.foes.index(s) > s.c.foes.index(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        s.sq += (1 - .26 * s.low - s.sq) * .3; s.lv = (s.lv - s.lean * .22) * .74
    def cell(s): k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; return q
    def wreck(s, power=1.8, n=5, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; s.turn = 0; shatter(s.c, s, n, power, None, 1.9, 20, 3, way); s.c.burst('ember', s.x, s.y, s.high, 6, 2.4, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
    def nears(s, gap=24, speed=.5, dy=0): m = s.c.me; s.way = lambda: (m.x + (gap if s.x > m.x else -gap), m.y + dy); s.speed = speed; return s
PRINT = ((0, 0), (1, 0), (0, -1), (-1, -2), (1, -2), (2, -1))
class Field(Stage):
    """the stage with the pack in it: what they shed, their breath, the way they leave in the grass"""
    def __init__(s, seed=5): super().__init__(176, 100, seed=seed); s.pack = []; s.ways = []; s.shreds = []; s.each.append(s._way); s.lv = 1
    def wake_(s, x, y, lv, vx, vy, v):
        w = [s.t, x, y, lv, vx / (v or 1), vy / (v or 1), random.randrange(99)]; r = getattr(s, 'ring', None)
        if r and r.on:                               # no even oval: the track is broken in three places, and runs in and out between them
            a = math.atan2((y - r.y) / r.r[1], (x - r.x) / r.r[0]) % math.tau
            if any(abs(a - q) < h for q, h in ((.75, .2), (2.5, .3), (4.45, .24))): return
            w[2] += round(3 * math.sin(a * 5 + 1)); w[1] += round(2 * math.sin(a * 7))
        s.ways.append(w)
    def _way(s, sc, t):
        left = []
        for w in s.ways:
            t0, x, y, lv, ux, uy, n = w; k = (t - t0) / (30, 36, 44)[lv - 1]
            if k >= 1: continue
            left.append(w); px = {}; r = (2, 3, 4)[lv - 1]
            for a in range(-4 - lv, 5 + lv):
                for b in range(-r, r + 1):
                    e = soft((round(x) + a) * 1.3, (round(y) + b) * 2.2, 3)
                    if e < k * 1.25 - .1 or abs(b) > r - (noise2(a, n) > .5): continue
                    q = round(a * ux - b * uy), round(a * uy * .8 + b * abs(ux) * .8)
                    if abs(b) == r: px[q] = 'g'
                    elif lv == 1: px[q] = 'g' if (a + n) % 4 < 2 and b % 2 else 'l'
                    elif lv == 2: px[q] = 'n' if e > .8 and abs(b) < 2 else 'g' if (a + b + n) % 3 else 'l'
                    else: px[q] = 'k' if e > .72 and k < .6 else 'w' if e > .42 and abs(b) < 3 else 'g'
            sc.flat(Cell(px), x, y)
        s.ways = left
    def shed(s, lv, x, y, up, vx=0, n=1, power=1.0):  # what comes off them: 1 torn grass, 2 breath and blue hair, 3 black tufts with a purple edge
        for _ in range(n):
            if lv == 1: s.bit(x + random.uniform(-5, 5), y, up * random.random(), vx * 4 + random.uniform(-.8, .8) * power, random.uniform(-.3, .3), random.uniform(.8, 1.7) * power, .13, 22, 'ggu', shape='leaf', sway=.3, rest=14, glow=False)
            else: s.shreds.append([s.t, x + random.uniform(-6, 6), y + random.uniform(-2, 2), up + random.uniform(0, 5), vx * 3 + random.uniform(-.5, .5) * power, random.uniform(.3, .9) * power, lv, random.randrange(99)])
        if len(s.each) and not getattr(s, 'hairs', 0): s.hairs = 1; s.each.append(s._hair)
    def _hair(s, sc, t):
        left = []
        for h in s.shreds:
            t0, x, y, up, vx, vu, lv, n = h; k = (t - t0) / (20 if lv == 2 else 28)
            if k >= 1: continue
            left.append(h); h[1] += vx; h[3] += vu; h[4] *= .93; h[5] = vu * .94 - .012; L = (4 if lv == 2 else 6) * min(1, k * 5 + .4) * (1 - max(0, k - .55) * 2); a = n + t * .07; px = {}
            for i in range(max(1, round(L))): u = i / max(1, L); w = (1.4 if lv == 3 else .7) * math.sin(min(1, u + .25) * math.pi); bx, by = math.cos(a + u * 1.3) * i, math.sin(a + u * 1.3) * i; [px.__setitem__((round(bx), round(by) + j), 'k' if lv == 3 else 'n') for j in range(-round(w), round(w) + 1)]
            if lv == 3: px.update({(x_, y_ - 1): 'p' for x_, y_ in list(px) if (x_, y_ - 1) not in px and (x_ + n) % 3})
            else: px.update({q: 'b' for q in list(px)[::3]})
            sc.put(Cell(px, True), h[1], h[2], lift=h[3], shadow=False, z=3)
        s.shreds = left
    def breath(s, x, y, up, lv, f, n=1):
        for i in range(n): s.puff(x + f * 3, y + 2, up, (1.6, 2.3, 2.8)[lv - 1], ('Wyl', 'WWyb', 'WWyb')[lv - 1], (14, 18, 22)[lv - 1], vx=f * .6, vu=.18, wait=i * 3)
    def plume(s, x, y, up, lv, f):                   # out of its nostrils, low into the grass before it: two torn tongues, gone in ten frames
        t0 = s.t; seed = random.randrange(99); L0 = 5 + 3.2 * lv
        def d(sc, t):
            k = t - t0
            if k > 10: return
            px = {}; a0 = k * 1.3; L = L0 * min(1, .4 + k * .2)
            for j in (0, 1):
                for i in range(round(L)):
                    q = i / L; h = (1 + .5 * lv) * math.sin((q * .8 + .15) * math.pi); b = q * (up * .55 + j * 2) + math.sin(i * .5 + k * .6 + j * 2) * .9 - j * 2
                    for e in range(-round(h), round(h) + 1):
                        if soft(i * .9 + seed - k, (b + e) * 1.4 + j * 7, seed) > .2 + k * .055: px[round(f * (a0 + i)), round(b + e)] = 'W' if e < 0 and k < 6 else 'y' if k < 8 else 'b'
            sc.put(Cell(px, True), x + f, y - 1, lift=up, shadow=False, z=-1)
        s.each.append(d)
SLOTS = {1: [(-28, 8)], 2: [(-28, -11), (-37, 7), (-9, 21)], 3: [(-28, -14), (-45, 4), (-25, 20), (-64, -12), (-62, 21), (30, 25), (36, -21)]}
def field(lv, x=88, y=62, n=None, dir='right', seed=5):
    c = Field(seed); c.lv = lv; me = Wolf(c, x, y, lv, dir); me.tone = CLAWS[lv]; me.thick = (.9, 1.15, 1.45)[lv - 1]; me.long = (3, 5, 7)[lv - 1]
    for i, (a, b) in enumerate(SLOTS[lv][:n]): h = Hound(c, x + a * me.f, y + b, lv, i, me.f); h.slot = (a, b)
    return c, me
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
def arms(l):                                         # first the pack, then the other weapon that lies in the grass: the oldest
    c, me = field(l, 86, 60)
    def g():
        yield from me.stand(18); c.pack[0].alert = 14; yield from me.go(26); yield from me.settle(4); yield from me.go(-52, 0, run=True); yield from me.settle(4)
        for h in c.pack: h.slot = None                # he turns, they stay and look at him
        for d in ('down', 'left', 'up', 'right'): me.dir = d; yield from me.stand(5)
        yield from me.stand(8)
        for h in c.pack: h.slot = None; h.rest = 30
        yield from me.go(26, 0, 1.6); [setattr(h, 'hidden', True) for h in c.pack]; e = Elder(c, 26, 58, 0); e.up = -24; yield from me.settle(4); yield from me.stand(22); e.near = l; yield from me.stand(18)
        e.near = 0; yield from me.go(14); yield from me.go(-14); me.dir = 'right'; e.free = False; c.go(e.to(8, up=-30)); yield from me.settle(4)
        for i, h in enumerate(c.pack): h.hidden = False; h.x, h.y = me.x + SLOTS[l][i][0], me.y + SLOTS[l][i][1]; h.lx, h.ly = h.x, h.y; h.slot = SLOTS[l][i]; h.rest = 6
        yield from me.stand(12)
    return film(c, g())
# ---- his blows: from the back and the hips, low
W1 = P(tilt=-16, twist=-32, rh=(10, -4, 21), lh=(7, 9, 2.5), chest=(0, -3, 0), rf=(5, -9, 0), lf=(5, -2, 0), jaw=.3, pitch=6, tail=(2, 3)); S1 = P(tilt=8, twist=32, rh=(0, 17, 9), lh=(8, 3, 3), chest=(0, 4, -1), rf=(5, -10, 0), lf=(5, 2, 0), jaw=1, tail=(4, -3)); E1 = P(tilt=12, twist=38, rh=(-6, 12, 3), lh=(9, -1, 5), chest=(0, 4, -3), rf=(5, -10, 0), lf=(5, 2, 0), jaw=1)
W2 = P(tilt=-4, twist=34, lh=(11, -5, 15), rh=(5, 8, 2), chest=(0, -1, -2), rf=(5, -3, 0), lf=(5, -9, 0), jaw=.4, pitch=8, tail=(1, -4)); S2 = P(tilt=2, twist=-34, lh=(2, 18, 13), rh=(9, -2, 6), chest=(0, 4, 1), rf=(5, 1, 0), lf=(5, -10, 0), jaw=1); E2 = P(tilt=-10, twist=-40, lh=(-3, 12, 22), rh=(9, -5, 9), chest=(0, 3, 2), rf=(5, 1, 0), lf=(5, -10, 0), jaw=.8)
W3 = P(tilt=20, squat=5, chest=(0, -4, -5), rh=(7, 5, 2), lh=(7, 6, 2), pitch=22, rf=(5, -8, 0), lf=(5, -5, 0), tail=(6, 0), mane=1.6); S3 = P(tilt=6, chest=(0, 6, 1), rh=(6, 2, 3), lh=(6, 4, 3), pitch=-14, rf=(5, -14, 1), lf=(5, -11, 0), head=(0, 2, 1), jaw=.6, tail=(5, 0), mane=1.6); E3 = P(tilt=-16, chest=(0, 4, 3), rh=(8, 10, 9), lh=(8, 11, 11), pitch=-26, rf=(5, -9, 0), lf=(5, -5, 0), jaw=1, mane=1.6)
FLAT = P(tilt=10, squat=6, chest=(0, 0, -6), rh=(9, 10, 1.8), lh=(9, 11, 1.8), pitch=0, rf=(7, -7, 0), lf=(7, -5, 0), head=(0, 1, -2), mane=.5, tail=(-3, 0)); BARK = P(tilt=-22, pitch=-38, jaw=1, rh=(8, 7, 5), lh=(8, 9, 7), mane=1.8, chest=(0, 0, 1)); BARKW = P(tilt=8, squat=3, pitch=14, chest=(0, -2, -4), rh=(7, 7, 2), lh=(7, 8, 2), mane=1.4)
SHOVE = dict(tilt=16, roll=14, twist=22, pitch=14, mane=1.5)
def gallop(me, n, at, hold=None, face=True):         # along a way of its own: at(i) -> x, y
    me.calm = False; q = 0
    for i in range(n):
        x, y = at(i); dx, dy = x - me.x, y - me.y; v = math.hypot(dx, dy)
        if face and v > .5: me.dir = ('right' if dx > 0 else 'left') if abs(dx) * .8 >= abs(dy) else ('down' if dy > 0 else 'up')
        me.x, me.y = x, y; q += v / 6.2; k = int(q) % 6; me.p = Pose(**{**RUN[k], **(hold or {})}).mix(Pose(**{**RUN[(k + 1) % 6], **(hold or {})}), q % 1); me.lift = max(0, math.sin((q % 6 - 5) / 2 * math.pi) * 3 if k == 5 else 0)
        if i % 5 == 0: me.c.dust(x - 9 * me.f, y, 5, me.f); me.c.burst('turf', x - 6 * me.f, y, 1, 2, 1.4, 180 if me.f > 0 else 0, 60, lift=1.4, shape='leaf', rest=16, glow=False)
        yield
    me.lift = 0
def bitten(c, h, f, vx=0, vy=0, up=1.5, stun=16, spin=0, size=1.0, wreck=False, hold=3, then=None):       # one of them has it in its own teeth: shut, carried with the mouth for a moment, torn loose
    lv = c.lv; w = -1 if h.yaw > 180 else 1; h.bit = c.t; h.jaw = .25; f.flash = 1; f.stunned = max(f.stunned, stun)
    def go():
        nonlocal vx, vy
        for i in range(hold):
            x, u = h.mouth()
            if not f.big and math.hypot(x - f.x, h.y - f.y) < 26: f.grip = h; f.x += (x + w * 4 - f.x) * .6; f.y += (h.y - 1 - f.y) * .4; f.lift = max(0, lerp(f.lift, u - f.high * .8, .5)); f.lean = (.16, -.18)[i % 2]
            yield
        f.grip = None; f.lean = 0; x, u = h.mouth()
        if f.hidden: return
        vx, vy = vx() if callable(vx) else (vx, vy); me = c.me
        if not callable(vx) and abs(f.x - me.x) < 26 and abs(f.y - me.y) < 14 and vx * (f.x - me.x) < 0 and c.lv == 3: vx = -vx      # never into his lap
        c.rips = [q for q in getattr(c, 'rips', []) if c.t - q[0] < 5]
        if not any(abs(f.x - q[1]) < 34 for q in c.rips): c.rips.append((c.t, f.x)); rip(c, x if not f.big else f.x - w * 7, max(f.y, h.y) + 1, max(4, u), lv, 1 if vx > 0 else -1 if vx < 0 else w, size)
        if wreck and not f.big: f.wreck(2.2, 5, .6 * (1 if vx > 0 else -1))
        else: f.hit(vx, vy, up, stun, spin, size=.4 + .2 * lv)
        c.burst('turf', f.x, f.y, 1, 2 + lv, 1.8, lift=1.5, shape='leaf', rest=20, glow=False); c.shed(lv, f.x, f.y, f.high, 0, lv, 1.6); c.jolt = max(c.jolt, 1 + lv // 2)
        if then: then()
    c.go(go())
def take(h, f, x, y, n=5, m=6, high=6, **k):         # it comes out of the grass, whole for a blink, its mouth lands on the foe, hangs on, tears, and it is in the grass again
    a, b, l0 = h.x, h.y, h.lift; w = 1 if f.x >= a else -1; h.slot = None; h.streak = 1.4; h.how = 'leap'; hold = k.get('hold', 3)
    for i in range(n):
        q = (i + 1) / n; h.jaw = 1 if i > n - 4 else .5; X, Y = f.x - w * (19 if f.big else 15), f.y + 2; h.x, h.y = lerp(a, X, q), lerp(b, Y, q); h.lift = lerp(l0, 3, q) + 4 * high * q * (1 - q); h.yaw = 90 if w > 0 else 270
        yield
    bitten(h.c, h, f, **k); h.streak = 0; vx = (x - h.x) / (hold + m)
    for i in range(hold): h.x += vx * .35; h.yaw = 90 if w > 0 else 270; yield
    a, b, l0 = h.x, h.y, h.lift
    for i in range(m): q = (i + 1) / m; h.x, h.y, h.lift = lerp(a, x, q), lerp(b, y, q), lerp(l0, 0, q) + 3 * high * q * (1 - q); h.jaw = 0; yield
    h.how, h.jaw, h.streak, h.lift = None, 0, 0, 0; h.sink = 2; h.c.thud(h.x, h.y, .3)
def leap(h, x, y, n=7, high=7, jaw=0, streak=1.2):   # the bare leap
    a, b = h.x, h.y; h.how, h.jaw, h.streak = 'leap', jaw, streak; h.slot = None
    for i in range(n):
        k = (i + 1) / n; h.x, h.y, h.lift = lerp(a, x, k), lerp(b, y, k), 4 * high * k * (1 - k)
        if h.v > .4: h.yaw = facing(x - a, (y - b) * 1.25)
        yield
    h.how, h.jaw, h.streak, h.lift = None, 0, 0, 0; h.sink = 2; h.c.thud(h.x, h.y, .3)
# ---- a: the ring
class Ring:
    """they run round him. a foe that comes to the rim is torn by the next of them and thrown in again, and the ring is a step closer"""
    R = ((70, 29), (59, 24.5), (48, 20), (37, 15.5))
    def __init__(s, c, first=0): s.c = c; s.near = first; s.max = 3; s.R = ((78, 33), (71, 30.5), (64, 28), (58, 26)) if c.lv == 3 else Ring.R; s.on = False; s.a = 0; s.r = list(s.R[first]); me = c.me; s.x, s.y = me.x, me.y; s.sp = 3.4; s.fast = 0; s.busy = {}; s.cool = {}; s.told = None; s.catch = True; s.stay = False; s.lead = 0; c.acts.insert(0, s); c.ring = s
    def start(s):
        s.on = True; n = len(s.c.pack)
        for i, h in enumerate(sorted(s.c.pack, key=lambda h: math.atan2((h.y - s.y) / s.r[1], (h.x - s.x) / s.r[0]))): h.slot = None; h.arc = i * math.tau / n; h.join = 0
        s.a = math.atan2((s.c.pack[0].y - s.y), (s.c.pack[0].x - s.x)) if n == 1 else math.pi
    def stop(s):
        s.on = False
        for i, h in enumerate(s.c.pack): h.slot = SLOTS[s.c.lv][i]
    def at(s, a, k=1): return s.x + math.cos(a) * s.r[0] * k, s.y + math.sin(a) * s.r[1] * k
    def rim(s, f): return math.hypot((f.x - s.x) / s.r[0], (f.y - s.y) / s.r[1])
    def tick(s):
        c, me = s.c, s.c.me
        if not s.stay: s.x += (max(72, min(104, me.x)) - s.x) * .07; s.y += (max(54, min(64, me.y)) - s.y) * .07
        R = s.R[s.near]; s.r[0] += (R[0] - s.r[0]) * .16; s.r[1] += (R[1] - s.r[1]) * .16
        if not s.on: return
        v = s.sp + s.near * .5 + s.fast; s.a += v / s.r[0] * 1.25
        for h in c.pack:
            if h in s.busy: continue
            if len(c.pack) == 1:                       # one alone can not close a ring: it goes to and fro on the side he looks to
                mid = 0 if me.dir == 'right' else math.pi if me.dir == 'left' else math.pi / 2 if me.dir == 'down' else -math.pi / 2; want = mid + math.sin(c.t * .09) * .75; d = (want - h.arc + math.pi) % math.tau - math.pi; h.arc += max(-.11, min(.11, d * .3)); a = h.arc
            else: a = s.a + h.arc
            x, y = s.at(a, 1 + .07 * math.sin(a * 2 + 1.7 * h.n) + .05 * math.sin(c.t * .13 + 2.4 * h.n)); h.join = min(1, getattr(h, 'join', 0) + .05); d = math.hypot(x - h.x, y - h.y); m = min(d, lerp(2.5, 9, h.join)); h.x += (x - h.x) / (d or 1) * m; h.y += (y - h.y) / (d or 1) * m
        if s.catch:
            for f in c.foes:
                if f.hidden or s.cool.get(f, 0) > c.t: continue
                e = s.rim(f)
                if (e > .84 and f.stunned > 0 and f.hits) if not f.big else (e > .36 and f.hits):
                    H = [h for h in c.pack if h not in s.busy]; H = min(H, key=lambda h: math.hypot(h.x - f.x, h.y - f.y), default=None)
                    if H and math.hypot(H.x - f.x, H.y - f.y) < (46 if len(c.pack) == 1 else 34): s.cool[f] = c.t + (28 if not f.big else 26); s.busy[H] = 1; c.go(s.bite(H, f))
    def bite(s, h, f):                               # it takes what came to the rim, tears, and throws it back to him
        c, me = s.c, s.c.me; a = math.atan2(f.y - s.y, f.x - s.x); w = 1 if f.x > s.x else -1; T = 10
        def told():
            if f.big: f.low = 1; f.dir = 'right' if h.x > f.x else 'left'; c.go(after(18, iter(lambda: setattr(f, 'low', 0), None)))
            else: s.near = min(s.max, s.near + 1)
            if s.told: s.told(); s.told = None
        side = 1 if h.x < f.x else -1; x1, y1 = f.x + side * 26, lerp(f.y, s.y + math.sin(a + .55) * s.r[1], .6) + 1
        yield from take(h, f, max(8, min(168, x1)), y1, vx=lambda: (-w * 1.2, 0) if f.big else ((me.x + w * (30 + 17 * sum(o is not f and not o.hidden and 0 < (o.x - me.x) * w < 40 for o in c.foes)) - f.x) / T / 1.25, (me.y + 2 - f.y) / T / 1.25), up=2.1, stun=20, spin=-w * 18, then=told)
        h.arc = math.atan2((h.y - s.y) / s.r[1], (h.x - s.x) / s.r[0]) - (s.a if len(c.pack) > 1 else 0); h.join = .35; s.busy.pop(h, None)
    def draw(s, sc): pass
def throw(c, me, v=4.4, reach=26, up=1.9, vy=0, back=0, size=1.0, cut=None):     # his own blow: they fly the way he strikes, a big one only rocks
    for f in ahead(c, reach, 12, back): w = me.f if (f.x - me.x) * me.f > -6 else -me.f; f.hit(w * v, vy + (f.y - me.y) * .05, up, 34, w * 14, cut=cut, size=size)
def room(c, me, go, gap=21):                         # he never runs through what he strikes
    return max(0, min(go, min((abs(f.x - me.x) - gap - (4 if f.big else 0) for f in ahead(c, 60, 12)), default=go)))
def come(c, me, gap=31, speed=1.9, most=16):          # a step or two at the nearest before him, till the blow lands
    d = lambda: min((abs(f.x - me.x) - (4 if f.big else 0) for f in ahead(c, 90, 14)), default=0); g = me.go(100 * me.f, 0, speed)
    for _ in range(most):
        if d() <= gap or next(g, 1) is not None: return
        yield
def a_one(c, me, v=4.6):
    yield from come(c, me); keys.tap('light'); yield from me.play(Key(W1, 6, -2)); yield from me.play(Key(S1, 2, room(c, me, 7), 'line', 'r')); throw(c, me, v, cut=30); yield from me.play(Key(E1, 2, 2, 'out', 'r'), Key(E1, 4)); yield from me.settle(5)
def a_two(c, me, v=4.6):
    yield from come(c, me); keys.tap('light'); yield from me.play(Key(W2, 6, -1)); yield from me.play(Key(S2, 2, room(c, me, 7), 'line', 'l')); throw(c, me, v, cut=-40); yield from me.play(Key(E2, 2, 1, 'out', 'l'), Key(E2, 4)); yield from me.settle(5)
def a_three(c, me, v=5.4):                            # low, then the skull and the whole back behind it
    yield from come(c, me, 38); keys.tap('light'); yield from me.play(Key(W3, 7, -4, 'both')); c.dust(me.x - 8 * me.f, me.y, 9, me.f); yield from me.play(Key(S3, 3, room(c, me, 18, 23), 'line', lift=2)); throw(c, me, v, 30, 2.2, size=1.4); c.thud(me.x + 12 * me.f, me.y, .5); yield from me.play(Key(E3, 3, 3, 'out', lift=0), Key(E3, 4, 1)); yield from me.settle(6)
def a_shove(c, me, n=26):                             # shoulder first: what is before him goes with him, into the teeth
    keys.press('light'); yield from me.play(Key(W3, 6, -2, 'both')); f = me.f; got = []; x0 = me.x; q = [0]
    def way(i): q[0] += min(3.6, 1.2 + i * .35); return x0 + q[0] * f, me.y
    for i, _ in enumerate(gallop(me, n, way, SHOVE, False)):
        me.dir = 'right' if f > 0 else 'left'
        for g in ahead(c, 22, 11):
            if g not in got and not g.big: got.append(g); g.hit(f, 0, 0, 30, scrap=False); g.grip = me; c.burst('spark', g.x, g.y, 8, 5, 2.4, 0 if f > 0 else 180, 80, life=10)
        for k, g in enumerate(got):
            if g.grip: g.x += (me.x + f * (22 + k * 14) - g.x) * .6; g.lean = .3 * f; g.stunned = 20; g.flash = -1
        if i > 9 and any(c.ring.rim(g) > .8 for g in got) or abs(me.x - c.ring.x) > c.ring.r[0] * .55: break
        yield
    keys.let('light')
    for g in got: g.grip = None; g.lean = 0; g.hit(f * 3.4, random.uniform(-.5, .5), 1.4, 34, f * 12)
    c.dust(me.x + 10 * f, me.y, 9, -f); yield from me.play(Key(S3, 3, 5), Key(E3, 5, 1)); yield from me.settle(6)
def a_through(c, me, after_=None):                    # a bark, he drops flat, and all of them come over him at once
    R = c.ring; keys.tap('heavy'); yield from me.play(Key(BARKW, 4, 0, 'both'), Key(BARK, 4, 0, 'snap')); c.breath(*[me.world('mouth')[i] for i in (0, 1, 2)], 2, me.f, 3); c.jolt = 3; yield from me.play(Key(BARK, 4)); R.catch = False; H = list(c.pack); power = R.near
    c.go(me.play(Key(FLAT, 4, 0, 'into'), Key(FLAT, (14, 20, 27)[c.lv - 1])))
    for h in H: R.busy[h] = 1
    # lines of their own, two at a time: behind his back, before his paws, and one over him. nobody lands on him. (delay, side it comes from, y beside him, height)
    LINE = {1: ((0, -1, -3, 26),), 2: ((0, -1, -15, 9), (3, 1, 23, 4), (7, -1, -2, 26)), 3: ((0, -1, -18, 7), (0, 1, 25, 3), (8, 1, -20, 8), (9, -1, 26, 3), (17, -1, -3, 26))}[c.lv]
    def over(h, d, side, dy, high): return sweep(c, h, d, me.x + side * 62, me.x - side * 58, me.y + dy, high, lambda f: c.lv == 3 or f.torn > max(1, 3 - power))
    free = sorted(H, key=lambda h: h.deep); left = {-1: sorted(free, key=lambda h: h.x), 1: sorted(free, key=lambda h: -h.x)}; used = []
    for d, side, dy, high in LINE: h = next(h for h in left[side] if h not in used and (not h.deep or len([q for q in left[side] if q not in used and not q.deep]) == 0)); used.append(h); c.go(over(h, d, side, dy, high))
    for h in H:
        if h not in used: h.rest_ = (h.x, h.y); R.busy.pop(h, None)
    yield from wait(15 + LINE[-1][0]); R.near = 0; yield from wait(5); R.catch = True; yield from me.settle(8)
def sweep(c, h, d, x0, x1, y, high, wreck=lambda f: False, n=11):     # one line of its own, side to side: it runs up to where the line begins, leaps, takes the first in its way, lands
    R = getattr(c, 'ring', None); a, b = h.x, h.y; x0, x1 = max(6, min(170, x0)), max(8, min(168, x1)); w = 1 if x1 > x0 else -1; hit = set(); h.slot = None
    if R: R.busy[h] = 1
    for i in range(5 + d): q = min(1, (i + 1) / 5); h.x, h.y = lerp(a, x0, q), lerp(b, y, q); yield
    a = h.x; h.how, h.streak = 'leap', 1.3
    for i in range(n):
        q = (i + 1) / n; h.x, h.lift = lerp(a, x1, q), 4 * high * q * (1 - q) if high > 20 else min(1, 5 * q * (1 - q)) * high; h.yaw = 90 if w > 0 else 270; near_ = [f for f in c.foes if not f.hidden and f not in hit and 0 < (f.x - h.x) * w < 30 and abs(f.y - y) < 24]; h.jaw = 1 if near_ and not hit else 0
        for f in near_:
            if (f.x - h.x) * w < 20 and not hit: hit.add(f); f.torn = getattr(f, 'torn', 0) + 1; bitten(c, h, f, w * 2.4, (f.y - c.me.y) * .06, 2.2, 30, w * 16, wreck=wreck(f), hold=2); break
        yield
    h.how, h.jaw, h.streak, h.lift = None, 0, 0, 0; h.sink = 2; c.thud(h.x, h.y, .4)
    if R: h.arc = math.atan2((h.y - R.y) / R.r[1], (h.x - R.x) / R.r[0]) - (R.a if len(c.pack) > 1 else 0); h.join = 0; R.busy.pop(h, None)
def a_join(c, me, stages, turns=1.0, out=None):       # he goes into the ring, one of them; it runs faster and closer, then he breaks out through the middle
    R = c.ring; keys.press('heavy', stages); yield from me.play(Key(BARKW, 5, -1, 'both')); R.stay = True; R.catch = False; a0 = math.atan2(.35, -me.f); n = 14
    x, y = R.at(a0); X, Y = me.x, me.y; yield from me.play(Key(BOUND, 3, 0, lift=5)); yield from gallop(me, 9, lambda i: (lerp(X, x, (i + 1) / 9), lerp(Y, y, (i + 1) / 9))); st = 0; a = a0; F = [f for f in c.foes if not f.hidden and not getattr(f, 'off', 0)]; i = 0; total = 11 + 9 * stages
    def way(i):
        nonlocal a, st
        if i % 9 == 4 and st < stages: st += 1; keys.stage(st); R.near = min(3, max(R.near, st)); R.fast = st * 1.1; c.jolt = 1 + st; c.shed(c.lv, me.x, me.y, 12, 0, 3 + st)
        a += (4.6 + st * .9) / R.r[0] * 1.2
        for k, f in enumerate(F):                    # it herds them: nobody gets out, they back into one another
            if not f.big and not f.hidden: f.way = None; tx, ty = R.x + (k - (len(F) - 1) / 2) * 17, R.y + (-7, 8, -5, 9)[k % 4]; f.x += (tx - f.x) * .05 * (1 + st); f.y += (ty - f.y) * .05 * (1 + st); f.dir = 'left' if (i // 7 + k) % 2 else 'right'; f.steps += 2
            if f.big and i % 13 == 5: H = min(c.pack, key=lambda h: math.hypot(h.x - f.x, h.y - f.y)); f.dir = 'right' if H.x > f.x else 'left'; bitten(c, H, f, 0, stun=12) if math.hypot(H.x - f.x, H.y - f.y) < 32 else None
        return R.at(a)
    yield from gallop(me, total, way, dict(mane=1.5, jaw=.4)); w = 1 if me.x < R.x else -1; me.dir = 'right' if w > 0 else 'left'; keys.let('heavy'); keys.stick(w, 0)
    if out: out()
    x0, y0 = me.x, me.y; yield from me.play(Key(W3, 4, -3, 'both')); me.y = y0; X = R.x + w * R.r[0] * 1.02; H = list(c.pack); far = abs(X - me.x); c.dust(me.x, me.y, 11, me.f)
    H = sorted(H, key=lambda h: (h.deep, abs(h.x - me.x)))[:(1, 2, 4)[c.lv - 1]]; [R.busy.__setitem__(h, 1) for h in H]
    for k, h in enumerate(H): c.go(sweep(c, h, 1 + 6 * (k // 2), me.x - w * 26, X - w * (16 + 30 * (k // 2) + 9 * (k % 2)), R.y + (-20, 23)[k % 2], 6, lambda f: st >= 2))
    x0 = me.x; hit = set(); g = me.play(Key(BOUND, 2, far * .2, 'line', lift=7), Key(P(BOUND, rh=(3, 18, 11), lh=(3, 18, 5), jaw=1), 5, far * .62, 'line', 'rl', lift=7), Key(LANDED, 2, far * .18, lift=0)); dy = (R.y - y0) / 9
    for _ in g:
        me.y += dy
        for f in F:
            if f not in hit and not f.hidden and (f.x - me.x) * w < 16: hit.add(f); f.hit(w * (3 + st * .5), (f.y - R.y) * .15 + random.uniform(-.7, .7), 2.6, 34, w * 18, cut=20, size=1.3); c.go(after(3, iter(functools.partial(done_, c, f, w, st >= 2, len(hit)), None)))
        yield
    c.thud(me.x + 8 * w, me.y, 1.1); R.near = 0; R.fast = 0; yield from me.play(Key(E3, 4, 2)); yield from me.settle(8); R.stay = False; R.catch = True
def done_(c, f, w, wreck, k=1):                      # what he threw before him is torn in the air by the one on that flank, two at most
    if f.hidden: return
    if k > 2 or f.big: f.wreck(2.2, 5, .6 * w) if wreck and not f.big else None; return
    h = min(c.pack, key=lambda h: math.hypot(h.x - f.x, h.y - f.y)); h.yaw = 90 if w > 0 else 270; bitten(c, h, f, w * 1.5, 0, 2.2, 26, w * 14, 1.1, wreck) if math.hypot(h.x - f.x, h.y - f.y) < 30 else f.wreck(2.2, 5, .6 * w) if wreck else None
def rest_home(c, me, x, y, f='right', n=16):          # back to where it began
    if math.hypot(x - me.x, y - me.y) > 6: yield from me.go(x - me.x, y - me.y, *((4.6, True) if math.hypot(x - me.x, y - me.y) > 34 else (2.2,)))
    me.x, me.y = x, y; me.dir = f; yield from me.settle(6); yield from me.stand(n)
def foes(c, *at): return [Mob(c, x, y, big, 'left' if x > c.me.x else 'right') for x, y, big in at]
def a_light(l):
    x0 = 62 if l == 1 else 80; c, me = field(l, x0, 60); R = Ring(c); A, B_ = foes(c, (x0 + 58, 62, 0), (-10, 58, 0)); A.nears(27, .6)
    def g():
        keys.say('one wolf runs on the side he looks to' if l == 1 else 'the pack circles him'); R.start(); yield from me.stand(18); keys.stick(1, 0); yield from wait(6); keys.stick(); A.way = None
        R.told = lambda: keys.say('into the ring: torn, thrown back to him'); yield from a_one(c, me); yield from me.stand(8)
        R.told = lambda: keys.say('each bite: the ring comes a step closer'); yield from a_two(c, me); B_.nears(25, 1.5); yield from me.stand(5)
        yield from a_three(c, me); yield from me.stand(8); me.dir = 'left'; keys.stick(-1, 0); yield from me.stand(6); keys.stick()
        keys.say('light held: shoulder first, he shoves them in'); yield from a_shove(c, me); yield from me.stand(12); R.stop(); [f.nears(62, 1) for f in (A, B_)]; yield from rest_home(c, me, x0, 60)
    return film(c, g())
def a_heavy(l):                                      # one blow, two of them bitten: two steps closer. that is what the heavy spends
    c, me = field(l, 80, 60); R = Ring(c); F = foes(c, (112, 62, 0), (130, 58, 0), *(((26, 60, 0),) if l > 1 else ()), *(((10, 72, 0),) if l > 2 else ())); [f.nears((27, 45, 34, 54)[k], .5, (2, -3, 0, 9)[k]) for k, f in enumerate(F)]
    def g():
        keys.say('bitten foes draw the ring closer'); R.start(); yield from me.stand(12); yield from come(c, me); keys.tap('light'); yield from me.play(Key(W1, 6, -2)); yield from me.play(Key(S1, 2, room(c, me, 7), 'line', 'r')); throw(c, me, 4.6, 46, cut=30); yield from me.play(Key(E1, 2, 2, 'out', 'r'), Key(E1, 4)); yield from me.settle(5); yield from me.stand((12, 10, 8)[l - 1]); R.near = max(2, R.near); [setattr(f, 'way', None) for f in F]
        keys.say('heavy: he drops flat, they go over him'); yield from a_through(c, me); [setattr(f, 'hidden', True) for f in F if abs(f.x - 88) > 90]; leave(F)
        G = foes(c, (178, 58, 0), (-10, 64, 0), *(((182, 74, 0),) if l > 1 else ())); F[:] = G; [f.nears(28 + 18 * (k > 1), 2.4, (0, 3, 6)[k]) for k, f in enumerate(G)]; keys.say('then the ring is wide again'); yield from me.stand((10, 8, 2)[l - 1])
        keys.say('heavy held: he runs in the ring, it closes in'); yield from a_join(c, me, l, out=lambda: keys.say('let go: he breaks out right through them')); R.stop(); leave(c.foes); yield from rest_home(c, me, 80, 60)
    return film(c, g())
# ---- b: heel. where he strikes, there one of them runs, straight, and lies down out there, two eyes. called, they come home to where he stands now
def run_(c, h, x, y, v=8, start=None, down=True, power=1.0, carry=0, once=None, hits=None): yield from run__(c, h, x, y, v, power, carry, once, down, hits, start)
def run__(c, h, x, y, v=8, power=1.0, carry=0, once=None, down=True, hits=None, start=None):       # one straight way through whatever stands in it
    if start:                                         # past him, not through him
        h.slot = None; a, b = h.x, h.y; n = max(2, round(math.dist((a, b), start) / 8))
        for i in range(n): h.x, h.y = lerp(a, start[0], (i + 1) / n), lerp(b, start[1], (i + 1) / n); yield
    a, b = h.x, h.y; L = math.hypot(x - a, y - b) or 1; ux, uy = (x - a) / L, (y - b) / L; hit = set() if hits is None else hits; h.slot = None; q = 0; n = 0; open_ = 0
    while q < L:
        q = min(L, q + min(v, 2.5 + n * 1.6, 1.6 + (L - q) * .28)); n += 1; h.x, h.y = a + ux * q, b + uy * q; h.streak = 1.3
        ne = [f for f in c.foes if not f.hidden and f not in hit and f.lift < 24 and 0 < (f.x - h.x) * ux + (f.y - h.y) * uy < 34 and abs((f.x - h.x) * -uy + (f.y - h.y) * ux) < 13]
        if ne: open_ = 5
        open_ -= 1; h.how, h.jaw = ('leap', 1) if open_ > 0 else (None, 0); h.lift = max(0, math.sin(open_ / 5 * math.pi) * 5) if open_ > 0 else 0
        for f in c.foes:
            if f not in hit and not f.hidden and f.lift < 24 and 0 < (f.x - h.x) * ux + (f.y - h.y) * uy < 19 and abs((f.x - h.x) * -uy + (f.y - h.y) * ux) < 13: hit.add(f); once(f, h) if once else None; bitten(c, h, f, ux * (1.6 * power + carry), uy * .8, 1.7 * power, 26, spin=(1 if ux > 0 else -1) * 12 * (power > 1), size=.9, hold=2)
        yield
    h.how, h.jaw, h.streak, h.lift = None, 0, 0, 0; c.dust(h.x, h.y, 6, 1 if ux < 0 else -1)
    if down: h.look = (c.me.x, c.me.y); h.alert = 400
def outs(c): return [h for h in c.pack if h.slot is None]
def homes(c): return sorted((h for h in c.pack if h.slot), key=lambda h: h.n)
def b_send(c, me, n=1, lane=(0,), far=104):            # the strike points, and they are gone. one alone is called back by the next blow, through what stands between
    if c.lv == 1 and not homes(c):
        h = c.pack[0]; h.look = None
        def back(): yield from run_(c, h, me.x - 22 * me.f, me.y + 15, down=False); h.slot = SLOTS[1][0]
        c.go(back()); return
    d = {'right': (1, 0), 'left': (-1, 0), 'down': (0, 1), 'up': (0, -1)}[me.dir]
    for k, h in enumerate(homes(c)[:n]):
        if c.lv == 3 and d[0]: x, y = LIE[h.n]; x = x if d[0] > 0 else 176 - x      # the seven fan out, each to a place of its own
        else: x, y = (max(12, min(160, me.x + d[0] * far)) - d[0] * h.n * 9, max(40, min(90, me.y + lane[k % len(lane)]))) if d[0] else (me.x + lane[k % len(lane)] * 1.6, 92 if d[1] > 0 else 34)
        v = (17 if y >= me.y else -15) if d[0] else 0; c.go(after(k * 5, run_(c, h, x, y, start=(me.x - 12 * d[0] + (0 if d[0] else 16), me.y + v))))
def b_blow(c, me, k=0, n=1, lane=(0,)):               # near him he bites and tears himself, far off they do
    keys.tap('light'); w, s_, e, h = ((W1, S1, E1, 'r'), (W2, S2, E2, 'l'), (W3, S3, E3, ''))[k]; yield from me.play(Key(w, 5, -2)); b_send(c, me, n, lane) if n else None; yield from me.play(Key(s_, 2, room(c, me, 5), 'line', h)); throw(c, me, 1.4, 27, 1.0, size=.8, cut=(30, -40, 10)[k]); yield from me.play(Key(e, 2, 1, 'out', h), Key(e, 4)); yield from me.settle(5)
CALLW = P(tilt=10, squat=4, chest=(0, -2, -5), pitch=16, twist=-14, rh=(8, 6, 2), lh=(8, 8, 2), mane=1.4); CALL = P(tilt=-12, pitch=-22, twist=20, jaw=1, rh=(9, 4, 4), lh=(9, 9, 6), mane=2, chest=(0, 1, 2), tail=(3, 0))
def b_call(c, me, most=26):                           # all of them home at once, each its own straight line to where he stands now
    keys.tap('heavy'); yield from me.play(Key(CALLW, 5, -1, 'both'), Key(CALL, 3, 0, 'snap')); x, y, u = me.world('mouth'); c.breath(x, y, u, 2, me.f, 4); c.jolt = 2; O = outs(c); n = {}
    def got(f, h): n[f] = n.get(f, 0) + 1
    def home(h, k):                                  # up to three by the shortest way to where he stands; the seven in pairs, one behind his back, one before his paws
        if c.lv < 3: yield from wait(k % 3); w = 1 if h.x < me.x else -1; x, y = me.x + w * (13 + 9 * (k % 3)), me.y + (-9, 9, -3)[k % 3]
        else: yield from wait(5 * (k // 2)); up = h.y < me.y; x, y = me.x - me.f * (24 + 12 * (k // 2)), me.y + (-20 if up else 22); yield from run_(c, h, me.x + 26 * (1 if h.x > me.x else -1), me.y + (-18 if up else 19), 9.5, power=1.15, once=got, down=False)
        yield from run_(c, h, max(6, x), y, 9.5, power=1.15, carry=.8, once=got, down=False); h.slot = SLOTS[c.lv][h.n]; h.look = None
    O.sort(key=lambda h: (abs(h.x - me.x) // 24, h.y))
    for k, h in enumerate(O): c.go(home(h, k))
    for i in range(most):
        me.p = CALL if i < 9 else me.p; yield
        for f, m in list(n.items()):
            if m >= 3 and not f.big and not f.hidden and f.lift > 2: f.wreck(2.4, 12); c.puff(f.x, f.y, 10, 6, 'Wyyb', 14); c.jolt = 4
        if i == 9: c.go(me.settle(8))
def b_hold(c, me, stages=1, n=30, then=None):         # the ones he sent take hold and do not let go; it can not step
    keys.press('light', stages); yield from me.play(Key(W1, 5, -2), Key(S1, 2, 4, 'line', 'r')); F = [f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0]; F.sort(key=lambda f: abs(f.x - me.x)); H = outs(c) or homes(c); H = sorted(H, key=lambda h: h.deep); P_ = [(h, F[i % len(F)]) for i, h in enumerate(H[:max(stages, 1) if len(F) > 1 or F and not F[0].big else 3])] if F else []; on = [1]; got = []
    def hang(h, f, k):
        side = (-1, 1, -1, 1)[k % 4] if f.big else (-1 if me.x < f.x else 1); X, Y = lambda: f.x - side * (17 if f.big else 16), lambda: f.y + (5, -4, 9, -8)[k % 4] * (1 if f.big else .3); a, b = h.x, h.y; h.slot = None; h.streak = 1.2
        yield from wait(k * 5)
        for i in range(12):
            q = (i + 1) / 12; h.x, h.y = lerp(a, X(), q), lerp(b, Y(), q)
            if i > 8: h.how, h.jaw = 'leap', 1
            yield
        bitten(c, h, f, side * .4, stun=20, up=0, hold=1); h.streak = 0; got.append(f); keys.stage(min(stages, len(got))) if stages > 1 else None; f.vu = 0; f.low = 1 if f.big else .5; j = 0
        while on[0]: j += 1; t = max(0, math.sin(j * .55 + k)) ** 2; h.x, h.y = X() - side * (t * 3), Y() + .5 * math.sin(j * 1.1); h.yaw = 90 if side > 0 else 270; h.jaw = .25; h.how = 'leap'; h.lift = 0; h.sink = 4; f.stunned = max(f.stunned, 6); f.lean = -side * .16 * t; f.vx = 0; f.lift = 0; (c.burst('turf', f.x, f.y, 1, 2, 1.6, lift=1.2, shape='leaf', rest=16, glow=False), c.shed(c.lv, h.x, h.y, 8, 0, 1)) if j % 11 == 3 else None; yield
        f.low = 0; f.lean = 0; bitten(c, h, f, -side * 2.4, 0, 2.3, 26, spin=-side * 14, size=1.1); yield from leap(h, h.x - side * 22, h.y + 2, 8, 6); yield from wait(4 + 4 * k); h.look = None; h.slot = SLOTS[c.lv][h.n]
    loose = [h for h in outs(c) if h not in [q for q, _ in P_]]
    for k, (h, f) in enumerate(P_): c.go(hang(h, f, k))
    yield from me.play(Key(E1, 4)); yield from me.settle(6)
    if then: yield from then()
    else: yield from wait(n)
    on[0] = 0; keys.let('light'); [c.go(after(8 + 5 * i, iter(lambda h=h: setattr(h, 'look', None) or setattr(h, 'slot', SLOTS[c.lv][h.n]), None))) for i, h in enumerate(loose)]; yield from me.play(Key(CALL, 3, 0, 'snap'), Key(CALL, 5)); yield from me.settle(7)
def b_hunt(c, me, stages, way, n, out=None):                    # he runs in front, they run with him, over all that is there; he stops, they go on past him
    keys.press('heavy', stages); yield from me.play(Key(BARKW, 5, -1, 'both')); hit = {}; st = 0; H = homes(c)
    for h in H: h.slot = None; h.look = None
    path = [(me.x - me.f * 3 * q, me.y) for q in range(50, 0, -1)]
    def step(i):                                      # they run where he ran, two and two, a gap behind him: a line, never a heap
        nonlocal st
        path.append((me.x, me.y))
        for k, h in enumerate(H):
            far, j = 34 + 31 * (k // 2) + 6 * (k % 2), len(path) - 1
            while j > 1 and far > 0: far -= math.dist(path[j], path[j - 1]); j -= 1
            (a, b), (d, e) = path[j - 1], path[j]; m = math.hypot(d - a, e - b) or 1; q = (-13, 13)[k % 2] if len(H) > 1 else 0; X, Y = d - (e - b) / m * q * .6, e + (d - a) / m * q; m = math.hypot(X - h.x, Y - h.y); v = min(m, 3 + i * .5, 8.5); h.x += (X - h.x) / (m or 1) * v; h.y += (Y - h.y) / (m or 1) * v
        if i % 13 == 5 and st < stages: st += 1; keys.stage(st); c.jolt = st; c.shed(c.lv, me.x, me.y, 14, 0, 2 + st)
        for f in c.foes:
            if f.hidden or f.lift > 14: continue
            if hit.get('me', {}).get(f, -99) < i - 20 and math.hypot(f.x - me.x, f.y - me.y) < 17: hit.setdefault('me', {})[f] = i; f.hit(me.f * 1.6, (1 if f.y >= me.y else -1) * 1.2, 2.2, 26, me.f * 12, size=.9)
            for h in H:
                if hit.get((h, f), -99) < i - 22 and hit.get(f, -99) < i - 7 and 0 < (f.x - h.x) * (1 if h.vx > 0 else -1) < 20 and abs(f.y - h.y) < 12: hit[h, f] = hit[f] = i; h.how, h.jaw = 'leap', 1; c.go(after(4, iter(lambda h=h: setattr(h, 'how', None) or setattr(h, 'jaw', 0), None))); bitten(c, h, f, h.vx * .3, 0, 1.6, 20, size=.8, hold=1)
        return way(i)
    yield from gallop(me, n, step, dict(mane=1.5)); keys.let('heavy'); w = me.f; c.dust(me.x + 8 * w, me.y, 12, -w); c.thud(me.x + 8 * w, me.y, .8)
    for k, h in enumerate(H):
        x, y = out[k] if out else (me.x + w * (74 + 8 * (k % 3)), me.y + (6, -8, 15, -3, -16, 10, 1)[k])
        if abs(y - me.y) < 15: y = me.y + (15 if k % 2 else -15)
        c.go(after(1 + (4 * k if len(H) > 3 else 6 * (k // 2)), run_(c, h, max(12, min(164, x)), max(38, min(92, y)), 9.5, power=1.5)))
    yield from me.play(Key(P(tilt=-10, squat=4, chest=(0, -3, -2), rh=(9, 13, 2), lh=(9, 14, 2), rf=(6, 3, 0), lf=(6, 1, 0), pitch=-8, jaw=1, mane=1.8), 4, 7), Key(CALL, 9, 2)); yield from me.settle(7)
def jab(f, me):                                       # a small one does not wait to be eaten: back on its legs, a step in, a snap at him
    w = 1 if me.x > f.x else -1
    for i in range(12):
        if f.stunned > 0 or f.grip or f.hidden: f.lean = 0; return
        if i < 4: f.lean = -.05 * (i + 1) * w
        elif i < 7: f.x += 3 * w; f.lean = .16 * w
        else: f.x -= 1.6 * w; f.lean *= .6
        yield
    f.lean = 0
def pester(c, F, n=110, every=22):
    for i in range(n):
        q = [f for f in F if not f.hidden and f.stunned <= 0 and f.way and abs(f.x - c.me.x) < 46]
        if i % every == every // 2 and q: c.go(jab(min(q, key=lambda f: abs(f.x - c.me.x)), c.me))
        yield
LIE = ((158, 58), (150, 84), (144, 42), (166, 72), (120, 90), (124, 38), (134, 72))
def b_light(l):
    c, me = field(l, 56, 62); F = foes(c, (98, 63, 0), (124, 54, 0), *(((112, 80, 0),) if l > 1 else ())); [f.nears(34 + 17 * k, 1.2, (0, -8, 14)[k]) for k, f in enumerate(F)]
    def g():
        c.go(pester(c, F)); keys.say(('it lies at his heels', 'they lie at his heels', 'they lie at his heels')[l - 1]); yield from me.stand(14); keys.stick(1, 0); yield from wait(4); keys.stick(); keys.say(('light: where he strikes, it runs, through all', 'light: where he strikes, one runs, through all', 'light: where he strikes, two run, through all')[l - 1]); yield from b_blow(c, me, 0, (1, 1, 2)[l - 1], ((0,), (0,), (-4, 16))[l - 1]); yield from me.stand(14)
        keys.say(('light again: back to him, through all', 'it stays out there: two eyes. the next', 'they stay out there. the next')[l - 1]); yield from b_blow(c, me, 1, (1, 1, 2)[l - 1], (-14, 24) if l > 2 else (14,)); yield from me.stand(12); keys.say(('and out again: it stays there, two eyes', 'three blows, three pairs of eyes', 'seven of them out there now')[l - 1]); yield from b_blow(c, me, 2, (1, 1, 3)[l - 1], (4, -20, 24) if l > 2 else (-12,)); yield from me.stand(18)
        keys.say('light held: those out there bite and hold'); yield from b_hold(c, me, l, 24); leave(F); keys.say('he lets go: torn, and back to his heels'); yield from me.stand(30)
    return film(c, g())
def b_heavy(l):                                       # it opens and ends with them out there: nobody walks home unasked
    c, me = field(l, 44, 60); F = foes(c, (104, 60, 0), *(((126, 68, 0),) if l > 1 else ()), *(((92, 74, 0),) if l > 2 else ())); [setattr(f, 'way', (f.x - 6, f.y)) for f in F]; [setattr(f, 'speed', .15) for f in F]
    for h, (x, y) in zip(c.pack, LIE): h.slot = None; h.x, h.y = h.lx, h.ly = x, y; h.look = (44, 60); h.yaw = 270
    def g():
        keys.say('they lie out there, where he sent them'); yield from me.stand(16); keys.stick(0, 1); keys.say('he steps so that the foe stands between'); yield from me.go(0, 10); me.dir = 'right'; keys.stick(); yield from me.stand(5)
        keys.say('heavy: all come home at once, through it'); yield from b_call(c, me, (30, 30, 34)[l - 1]); yield from me.stand(4); leave(F); G = foes(c, (178, 62, 0), (-8, 52, 0), *(((186, 78, 0),) if l > 1 else ())); [setattr(f, 'way', (x, f.y)) for f, x in zip(G, (124, 26, 146))]; [setattr(f, 'speed', 1.8) for f in G]; yield from me.stand(12)
        keys.say('heavy held: the hunt, he leads, you steer'); x0, y0 = me.x, me.y; T = 42 + 3 * l; keys.stick(1, 0)
        def way(i): k = (i + 1) / T; k = k * (.45 + .55 * min(1, k * 3)); a = 2.4 - k * math.tau; q = min(1, k * 5); return lerp(x0, 88 + 56 * math.cos(a), q), lerp(y0, 62 + 17 * math.sin(a), q)
        yield from b_hunt(c, me, l, way, T, LIE); keys.say('he stops, they go on past him and lie down'); yield from me.stand(12); leave(c.foes); yield from rest_home(c, me, 44, 60, n=14)
    return film(c, g())
# ---- c: the oldest. one alone, as old as the wood; it follows him, he is the bait
NECK = SKIN = GLOOM = None                           # oldest.py: another look of it: the neck's tones, a hand on its px, the ground before it
class Elder(Act):
    """its head in the grass. near 0..3: how far it dares: eyes, brow, breath, jaws. follows him at a length, never in haste"""
    D = (70, 58, 48, 40)
    def __init__(s, c, x, y, near=0): super().__init__(c, {}, x, y, 'right'); s.lv = c.lv; s.near = near; s.up = s.goal(); s.jaw = s.pitch = 0; s.big = 100; s.free = True; s.f = 1; s.yaw = None; s.v = 0; s.open = None; s.dark = 0; s.gone = False; s.sh = 0; c.acts.insert(0, s); c.old = s; s.wide = (17, 21, 29)[s.lv - 1]; s.duck = 0
    def goal(s): return (2.6, 4.2, 6.2, 8.6)[s.near] * (.7 + .4 * s.lv)
    def tick(s):
        s.flash -= 1; c, me = s.c, s.c.me
        if s.free:
            d = me.x - s.x; D = s.D[s.near] * (.82 + .1 * s.lv); w = 1 if d > 0 else -1; s.duck -= 1
            if w != s.f and abs(d) > 9 and s.duck <= 0: s.duck = 14        # it does not flip: down into the grass, round, and up again
            if s.duck == 7: s.f = w
            if s.duck > 0: s.up += (-26 - s.up) * .45 if s.duck > 6 else 0
            t = min(2.6, max(0, abs(d) - D) * .12); s.v += (t - s.v) * .2; s.x += w * s.v; s.y += max(-1, min(1, (me.y - 4 - s.y) * .08)); s.x = max(4, min(172, s.x)); s.up += (s.goal() + math.sin(c.t * .11) * .8 - s.up) * (.12 if s.duck <= 0 else .2 if s.duck < 7 else 0); s.jaw += ((0, 0, .25, .5)[s.near] - s.jaw) * .15; s.pitch += ((0, 4, 6, 4)[s.near] - s.pitch) * .1; s.big += (100 - s.big) * .15
            if s.v > .5 and c.t % 3 == 0: c.wake_(s.x, s.y + random.uniform(-3, 3), s.lv, s.f, 0, 1); c.wake_(s.x, s.y + random.uniform(-6, 5), s.lv, s.f, 0, 1)
            if (s.lv > 1 or s.near) and (c.t + 9) % (46 - 8 * s.near) == 0 and s.duck <= 0: n = s.pic()[2]; c.plume(s.x + n[0], s.y, max(2, s.up - n[1]), s.lv, s.f)
    def pic(s): return elder(s.lv, s.yaw if s.yaw is not None else 90 if s.f > 0 else 270, s.jaw, s.pitch, s.big)
    def mouth(s): g = s.pic()[3]; return s.x + g[0], s.up - g[1]
    def draw(s, sc):
        if s.gone: return
        q, eyes, _, _ = s.pic(); c = s.c; u = round(s.up); px = {}; back = s.wide * 1.15 * s.big / 100; t = c.t; w0 = round(s.x)
        for (x, y), v in q.items():
            d = -x * s.f - back * .55
            if y - u > -round(3.6 * noise2((w0 + x) // 2, 5)) or (d > 0 and soft(x * .8 + t * .1 * s.f, y * .9, 11) < d / back * 1.5): continue
            px[x, y - u] = v
        look = {(a + e, b - u + g): px[a + e, b - u + g] for a, b in eyes for e in range(-2 - s.lv // 2, 3 + s.lv // 2) for g in (-1, 0, 1) if (a + e, b - u + g) in px}
        if (t % 71) < 3 and s.free: [px.__setitem__((a + e, b - u), 'k') for a, b in eyes for e in range(-3, 4) if (a + e, b - u) in px]
        w = s.wide; T_ = (NECK or {1: 'kkwu', 2: 'kknb', 3: 'kkkp'})[s.lv]; H = u - round(w * .1)
        for j in range(max(0, H)):                    # the neck comes up with it, black fur all the way down
            m = j / max(1, H); hw = w * (.5 + .34 * m) * s.big / 100; mx = -s.f * w * (.42 + .25 * m * m); y = -H + j
            for x in range(round(mx - hw - 5), round(mx + hw + 6)):
                e = (x - mx) / hw; g = (soft(x * .9 + 50, y * .45 + abs(x) * .3, 21) - .5); lit = -e * .9 + g * 1.5 - m * .3
                if abs(e) < .86 + g * .7 + (.12 if (y + x // 2) % 5 < 2 else 0): px.setdefault((x, y), T_[3 if lit > .95 else 2 if lit > .55 else 0])
        if SKIN: px = SKIN(s, px, u, eyes)
        sc.flat(Cell({(x, y): 'k' if e < .3 and s.lv > 1 else 'n' if s.lv > 1 and e < .45 else 'g' for x in range(-w - 6, w + 7) for y in range(-6, 7) if (e := math.hypot(x / w, y / 5.5) * .8 + (soft(x + round(s.x), y * 2, 4) - .5) * .7) < (.62 if s.free else .85)}), s.x - 3 * s.f, s.y)
        if s.up < 14 + 4 * s.lv: blades(px, -w - 1, w + 1, s.x, -s.v * s.f, t, 1.15 if s.free else 1.4, 1 if s.lv < 3 else 2); px.update(look)
        if px: sc.put(Cell(px, True), s.x + s.sh * (1 if t % 2 else -1), s.y, shadow=False, z=s.z)
    def to(s, n, x=None, y=None, up=None, jaw=None, pitch=None, big=None, how='both', hop=0):
        A = (s.x, s.y, s.up, s.jaw, s.pitch, s.big); B = [a if b is None else b for a, b in zip(A, (x, y, up, jaw, pitch, big))]; s.free = False
        for i in range(n): k = EASE[how]((i + 1) / n); s.x, s.y, s.up, s.jaw, s.pitch, s.big = (lerp(a, b, k) for a, b in zip(A, B)); s.up += hop * 4 * k * (1 - k); yield
def bitemark(c, x, y, r):                             # the earth where it shut: two torn bows of holes, the turf between them ripped
    px = {}
    for a in range(-round(r) - 2, round(r) + 3):
        for b in range(-round(r * .42) - 1, round(r * .42) + 2):
            e = math.hypot(a / r, b / (r * .38)); m = noise2(a // 3, b > 0, 5)
            if .6 + .2 * noise2(a // 5, b > 0, 9) < e < .85 + .3 * m and soft(a * .9, b * .6 + 30, 2) > .42: px[a, b] = 'k' if e < .92 and soft(a * .9, b * .6 + 30, 2) > .62 else 'w'
            elif e < .7 and soft(a * 1.2, b * 2, 8) > .52: px[a, b] = 'w' if noise2(a, b) > .3 else 'g'
    t0 = c.t
    def d(sc, t):
        k = (t - t0 - 26) / 26
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0], q[1], 6) > k}), x, y)
    c.each.append(d)
def clods(c, x, y, n, power):                         # lumps of turf, five px and more, dark below and green on top, thrown and gone
    L = [[x + random.uniform(-9, 9), y + random.uniform(-3, 3), 2, random.uniform(-1.9, 1.9) * power, random.uniform(1.5, 3) * power, random.randrange(4)] for _ in range(n)]; t0 = c.t
    def d(sc, t):
        for q in L:
            q[0] += q[3]; q[2] += q[4]; q[4] -= .36
            if q[2] <= 0: q[2] = 0; q[3] = q[4] = 0
            if t - t0 < 20 + q[5] * 2: sc.put(Cell({(a, b): 'g' if b < -1 else 'w' if (a + q[5]) % 3 else 'k' for a in range(-1, 2 + q[5] % 2) for b in range(-2, 1) if (a, b) not in ((-1, -2), (1 + q[5] % 2, 0))}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def swallow(c, e, X, Y, r, hold=True):               # it shuts. all that stood there is in it and stays in its teeth
    got = [f for f in c.foes if not f.hidden and abs(f.x - X) < r + f.w * .4 and abs(f.y - Y) < 15 + r * .25]; lv = c.lv
    c.jolt = 3 + 2 * lv; c.thud(X, Y, .8 + .5 * lv); bitemark(c, X, Y + 1, 9 + 7 * lv); clods(c, X, Y, 4 + 2 * lv, 1 + .25 * lv); c.shed(lv, X, Y, 8, 0, 3 + 2 * lv, 2.4)
    for f in got: f.flash = 2; f.stunned = 60; f.grip = e; f.way = None
    return got
def carry(e, got, n):                                # they hang in the teeth: side by side along the jaw, thrown about with the head
    for i in range(n):
        gx, gu = e.mouth(); g0 = e.x; w = e.f
        for k, f in enumerate(got):
            u = 3 if f.big else 0; tx = lerp(gx, g0, .34 * k) + w * (9 - 3 * k); f.x += (tx - f.x) * .7; f.y = e.y - 1; f.lift = max(0, lerp(f.lift, gu - f.high * .75 - u, .7)); f.lean = (.14, -.14)[(i + k) % 2]; f.stunned = 40; f.sq = .9
        yield
def spit(c, e, got, wreck, way):                     # torn loose, each his own way
    for k, f in enumerate(got):
        f.grip = None; f.lean = 0; v = way if k % 2 == 0 else -way
        if wreck and not f.big: rip(c, f.x, f.y, f.lift + 8, c.lv, way, .8); f.wreck(2.3, 5, v * .6)
        elif not f.big: rip(c, f.x, f.y, f.lift + 8, c.lv, way, .8); f.hit(v * (2.2 + .5 * k), 0, 1.8, 34, spin=v * 14, size=.8)
        else: f.hit(way * 1.2, 0, 0, 50, size=1); f.lift = 0; f.low = 1.5; c.go(after(44, iter(lambda f=f: setattr(f, 'low', 0), None)))
def both(a, b):                                      # two things at once, as long as the first
    for _ in a: next(b, None); yield
def c_snap(c, me, X, Y, late=0):                      # it bites where he stood
    e = c.old; near_ = e.near; w = 1 if X >= e.x else -1; e.free = False; e.f = w; r = (15, 20, 25, 31)[near_] * (.75 + .14 * c.lv); x0, y0 = e.x, e.y; g = elder(c.lv, 90 if w > 0 else 270, 1, 10, 100)[3]
    yield from e.to(4 + late, x=e.x - w * 5, up=e.up + 7 + 2 * near_, jaw=1, pitch=-14, how='both'); e.z = 3; yield from e.to(3, x=X - g[0], y=Y + 1, up=9 + g[1] * .4 + 4 * c.lv, jaw=1, pitch=8, big=100 + 8 * near_, how='into', hop=5)
    yield from e.to(1, jaw=.5, pitch=6, up=9 + 3.5 * c.lv); got = swallow(c, e, X, Y, r); big = any(f.big for f in got); e.sh = 1; e.z = 3; yield from both(wait(3 + near_), carry(e, got, 99)); e.sh = 0; x1, u1 = e.x, e.up
    if big:                                          # it can not be thrown: up a little, and down into the ground, twice
        for q in (0, 1): yield from both(e.to(6, x=x1 - 5 * w, up=u1 + 8, pitch=-12, jaw=.45), carry(e, got, 99)); yield from both(e.to(3, x=x1 + 3 * w, up=u1 - 1, pitch=16, jaw=.45, how='into'), carry(e, got, 99)); c.thud(e.mouth()[0], Y, 1.2); c.jolt = 5; [setattr(f, 'flash', 2) or setattr(f, 'low', 1.5) for f in got]; bitemark(c, e.mouth()[0], Y + 1, 14)
    else:                                            # two shakes from the neck
        for q in range(2 if got else 0): yield from both(e.to(3, x=x1 - 7 * w, up=u1 + 5, pitch=-14, jaw=.45, how='snap'), carry(e, got, 99)); yield from both(e.to(3, x=x1 + 6 * w, up=u1 - 1, pitch=14, jaw=.45, how='snap'), carry(e, got, 99)); c.jolt = 2; c.shed(c.lv, e.mouth()[0], Y, 12, 0, 1 + c.lv, 2)
    spit(c, e, got, near_ >= 2, w); yield from e.to(2, jaw=.8); e.z = 0; yield from e.to(9, x=lerp(x0, X, .2), y=y0, up=-14 * (.7 + .4 * c.lv), jaw=0, pitch=6, big=100, how='both'); e.near = 0; e.free = True; e.v = 0; e.duck = 0
def c_blow(c, me, k):                                 # strikes, and gives ground: the smell of it calls the other one nearer
    keys.tap('light'); w, s_, e, h = ((W1, S1, E1, 'r'), (W2, S2, E2, 'l'), (W3, S3, E3, ''))[k]; yield from come(c, me, 30, most=8); yield from me.play(Key(w, 6, -2)); yield from me.play(Key(s_, 2, room(c, me, 6), 'line', h)); n = [f for f in ahead(c, 28, 12)]; throw(c, me, 1.2, 28, .9, size=.9, cut=(30, -40, 10)[k])
    if n: c.old.near = min(3, c.old.near + 1); c.shed(c.lv, c.old.x, c.old.y, 8, 0, 2)
    yield from me.play(Key(e, 2, 0, 'out', h), Key(e, 3)); yield from me.play(Key(P(squat=4, tilt=6, chest=(0, -2, -4), rh=(8, 8, 2), lh=(8, 9, 2), pitch=4), 5, -6, 'out')); yield from me.settle(4)
def c_bait(c, me, side=1, far=27):                    # he is gone, down or up the view; what wanted him steps onto the place, and the jaws are there
    keys.tap('heavy'); f0 = me.dir; X, Y = me.x + me.f * 9, me.y; F = [f for f in c.foes if not f.hidden and abs(f.x - X) < 48]; c.go(c_snap(c, me, X, Y, 5)); keys.stick(0, side)
    yield from me.play(Key(BARKW, 3, 0, 'both')); me.dir = 'down' if side > 0 else 'up'; c.dust(me.x, me.y, 8, 1); me.solid = False
    for k, f in enumerate(sorted(F, key=lambda f: abs(f.x - X))): f.stunned = 0; f.way = (X + 4 + 17 * k, Y + (0, -3, 3)[k % 3]); f.speed = 4.4
    yield from me.play(Key(BOUND, 2, far * .3, 'line', lift=6), Key(BOUND, 3, far * .55, 'line', lift=5), Key(LANDED, 2, far * .15, lift=0)); me.solid = True; c.dust(me.x, me.y, 7, -1); keys.stick(); me.dir = f0; yield from me.play(Key(FLAT, 4, 0, 'both'))
    yield from me.play(Key(FLAT, 18)); yield from me.settle(6)
def c_back(c, me, far=64, n=0):                        # backwards, low, growling; they come after him
    keys.press('light'); [f.nears(23 + 17 * i, 1.8) for i, f in enumerate(sorted((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - me.x)))]; f0 = me.f; g = me.go(-far * f0, 0, 2.0, hold=dict(tilt=6, jaw=.6, mane=1.7, squat=2), turn=False)
    for i, _ in enumerate(g):
        if i % 12 == 6: c.dust(me.x + 9 * f0, me.y, 5, f0); c.breath(*me.world('mouth'), 1, f0)
        yield
    keys.let('light'); yield from me.settle(5)
def c_rise(c, me, stages, X):                          # it gets up out of the grass behind him, and all before him is one bite
    e = c.old; keys.press('heavy', stages); w = me.f; e.free = False; e.f = w; e.duck = 0; S = .7 + .3 * c.lv; t0 = c.t; end = [0]
    def dark(sc, t):                                  # the grass goes dark before it: a torn shadow, as far as the bite will reach
        k = min(1, (t - t0) / (8 + 12 * stages)) * (1 if not end[0] else max(0, 1 - (t - end[0]) / 12)); R = (26 + 12 * stages) * k
        if k > 0: sc.flat(Cell({(x, y): (GLOOM[0] if q < .42 else GLOOM[1] if q < .72 else 'g') if GLOOM else ('k' if c.lv > 2 else 'n') if q < .42 and (x + y) % 2 else 'n' if q < .72 and (x + 2 * y) % 3 else 'g' for x in range(-round(R) - 4, round(R) + 5) for y in range(-round(R * .36) - 2, round(R * .36) + 3) if (q := math.hypot(x / max(1, R), y / max(1, R * .36)) + (soft(x * .7 + t * .1, y * 1.2, 6) - .5) * .5) < 1}), X, me.y + 2)
    c.each.append(dark); c.go(me.play(Key(W3, 6, -2, 'both'), Key(P(FLAT, jaw=.3, mane=1.8), 5))); yield from e.to(10, x=me.x - w * (13 + 4 * c.lv), y=me.y - 7, up=2 * S, jaw=.2, pitch=2)
    for i in range(stages):
        keys.stage(i + 1); c.jolt = 2 + i; clods(c, e.x, e.y + 3, 5, .9); c.shed(c.lv, e.x, e.y, 14, 0, 4, 2); yield from e.to(7, up=min((13, 20, 24)[c.lv - 1], (13 + 8 * i) * S) + 3, jaw=(.35, .7, 1)[i], pitch=-6 - 7 * i, big=104 + 9 * i, how='out'); e.sh = 1 if i else 0; yield from e.to(3, up=min((13, 20, 24)[c.lv - 1], (13 + 8 * i) * S) + 4)
    e.sh = 0; keys.let('heavy'); r = (24, 34, 48)[stages - 1]; yield from e.to(4, x=e.x - 6 * w, up=e.up, jaw=1, pitch=-26); g = elder(c.lv, 90 if w > 0 else 270, 1, 20, 125)[3]; e.z = 16; end[0] = c.t
    yield from e.to(4, x=X - g[0], y=me.y + 2, up=10 + 7 * c.lv, jaw=1, pitch=16, big=112 + 6 * stages, how='into', hop=9); me.z = 20; c.flash = 1 if c.lv == 3 else 0
    yield from e.to(1, jaw=.45, up=10 + 5 * c.lv, pitch=8); got = swallow(c, e, X, me.y, r); c.stop = 2; e.sh = 2; yield from both(wait(5 + 2 * stages), carry(e, got, 99)); e.sh = 0; x1 = e.x; yield from both(e.to(4, x=x1 - 5 * w, pitch=-4, how='snap'), carry(e, got, 99)); yield from both(e.to(3, x=x1 + 4 * w, pitch=14, how='into'), carry(e, got, 99)); spit(c, e, got, True, w); c.jolt = 5; e.z = 4; c.go(after(3, me.settle(9))); yield from e.to(12, up=-20 * S, pitch=14, big=100, how='into'); me.z = 0; e.gone = True; c.thud(e.x, e.y, .6); e.x = me.x - w * 74; e.near = 0; e.up = e.goal(); e.gone = False; e.free = True
def alone(l, x, y, near=0, ex=None): c, me = field(l, x, y, 0); e = Elder(c, x - 62 if ex is None else ex, y - 4, near); return c, me, e
def c_light(l):
    c, me, e = alone(l, 92, 62, 0, 26); F = foes(c, (132, 64, 0), *(((158, 54, 0),) if l > 1 else ()), *(((166, 76, 0),) if l > 2 else ())); [f.nears(29 + 17 * k, .7, (0, -9, 13)[k]) for k, f in enumerate(F)]
    def g():
        keys.say(('an old one lies alone in the grass behind him', 'one alone lies in the grass behind him', 'the oldest lies in the grass behind him')[l - 1]); yield from me.stand(14); keys.say('light: each blow that lands calls it nearer'); yield from c_blow(c, me, 0); yield from me.stand(4); yield from c_blow(c, me, 1); yield from me.stand(3); keys.say('muzzle, then teeth, then open jaws'); yield from c_blow(c, me, 2); yield from me.stand(7)
        keys.say('light held: he backs off past it, they follow'); keys.stick(-1, 0); yield from c_back(c, me, me.x - 30); keys.stick(); keys.say('now they stand right before its jaws'); e.f = 1; yield from me.stand(16); leave(F); e.near = 0; e.free = False; e.f = 1; c.go(e.to(8, up=-24)); yield from me.go(92 - me.x, run=True); e.x = 26; yield from me.settle(5); e.free = True; yield from me.stand(12)
    return film(c, g())
def c_heavy(l):
    c, me, e = alone(l, 74, 60, l, 28); F = foes(c, (108, 62, 0), *(((130, 54, 0),) if l > 1 else ()), *(((126, 74, 0),) if l > 2 else ())); [f.nears(28 + 15 * (k > 0), .8, (0, -8, 12)[k]) for k, f in enumerate(F)]
    def g():
        keys.say('it is close behind him, they close in'); yield from me.stand(20); keys.say('heavy: he leaps aside, they step into its jaws'); yield from c_bait(c, me); leave(F)
        yield from me.go(74 - me.x, 60 - me.y, 3); me.dir = 'right'; G = foes(c, (178, 57, 0), (190, 68, 0), *(((204, 58, 0),) if l > 1 else ()), *(((214, 74, 0),) if l > 2 else ())); [setattr(f, 'way', ((107, 57), (124, 68), (141, 55), (143, 76))[k]) for k, f in enumerate(G)]; [setattr(f, 'speed', 2.4) for f in G]; keys.say('heavy held: the dark grows, it gets up'); yield from me.settle(5); yield from me.stand(6); c.go(after(12 + 12 * l, iter(lambda: keys.say('let go: one bite, the whole field'), None))); yield from c_rise(c, me, l, 74 + 42 + 2 * l); e.near = l; yield from me.stand(18)
    return film(c, g())
# ---- the big one, and the whole of it
def ram(G, me, far=26):                              # a big one puts its head down and comes; who stands there is thrown back
    G.way = None; G.held_ = True; w = 1 if me.x > G.x else -1; G.dir = 'right' if w > 0 else 'left'
    for i in range(10): G.lean = -.02 * i * w; G.lv = 0; yield
    for i in range(4): G.x += far / 4 * w; G.lean = .28 * w; yield
    G.c.dust(G.x, G.y, 8, -w); G.held_ = False
    if abs(me.x - G.x) < 30 and abs(me.y - G.y) < 13 and me.solid: G.c.hit(me.x + 8 * -w, me.y, 14, 0 if w > 0 else 180, False, 7, 2); G.c.go(me.struck(-1))
def a_big(l):
    c, me = field(l, 70, 60); R = Ring(c); G, = foes(c, (128, 62, 1)); G.nears(32, .6)
    def g():
        keys.say('big ones can not be thrown into the ring'); R.start(); yield from me.stand(10); R.told = lambda: keys.say('but struck, it is bitten from behind and turns'); yield from a_one(c, me); yield from me.stand(12); yield from a_two(c, me); yield from me.stand(9); keys.say('it shows him its back'); yield from a_three(c, me); yield from me.stand(6); G.way = None; R.near = 3; yield from me.stand(4)
        keys.say('heavy: all of them over it'); yield from a_through(c, me); G.wreck(2, 14, .8); c.jolt = 5; yield from me.stand(16); R.stop(); yield from rest_home(c, me, 70, 60)
    return film(c, g())
def b_big(l):
    c, me = field(l, 66, 60); G, = foes(c, (138, 62, 1)); G.nears(48, .5)
    def g():
        yield from me.stand(16); keys.say('light held: one at each leg of the big one'); G.way = None
        def free():
            keys.say('it can not step, he has both paws free'); yield from me.stand(4)
            for w, s_, e, h in ((W2, S2, E2, 'l'), (W1, S1, E1, 'r')): yield from come(c, me, 34); yield from me.play(Key(w, 6, -1), Key(s_, 2, room(c, me, 6), 'line', h)); throw(c, me, .8, 32, 0, size=1.2, cut=30 if h == 'r' else -40); yield from me.play(Key(e, 2, 0, 'out', h), Key(e, 3)); yield from me.settle(4)
        yield from b_hold(c, me, 3, then=free); keys.say('then out past it, all three, and home'); keys.stick(1, 0); yield from b_blow(c, me, 0, 3, (0, 14, -14)); yield from me.stand(8); keys.stick(); keys.say('heavy: home, through it'); yield from b_call(c, me, 22); yield from come(c, me, 40); yield from me.play(Key(W3, 6, -3, 'both'), Key(S3, 3, room(c, me, 16, 24), 'line')); G.wreck(2, 14, .8); c.thud(G.x, G.y, 1); yield from me.play(Key(E3, 5)); yield from me.settle(7); yield from rest_home(c, me, 66, 60)
    return film(c, g())
def c_big(l):
    c, me, e = alone(l, 70, 60, 1, 18); G, = foes(c, (124, 62, 1)); G.nears(34, .7)
    def g():
        keys.say('the big one does not fear him'); yield from me.stand(14); yield from c_blow(c, me, 0); yield from me.stand(3); yield from c_blow(c, me, 1); keys.say('but something bigger is behind him'); yield from me.stand(8); keys.say('heavy: he is gone, it walks into the jaws'); yield from c_bait(c, me)
        keys.say('pressed into the ground twice: it lies there'); yield from me.stand(4); yield from me.go(-16, 60 - me.y, 3.5); me.dir = 'right'; yield from come(c, me, 40); yield from me.play(Key(W3, 6, -3, 'both'), Key(S3, 3, room(c, me, 16, 24), 'line')); throw(c, me, 1, 34, 0, size=1.4); yield from me.play(Key(E3, 4)); G.wreck(2, 9, .8); c.jolt = 4; yield from me.settle(7); yield from rest_home(c, me, 70, 60); e.near = 1; yield from me.stand(12)
    return film(c, g())
def leave(F): [f.nears(130, 3) and setattr(f, 'off', True) for f in F if not f.hidden]
def a_fight(l):
    c, me = field(l, 80, 60); R = Ring(c); A, B_, G = foes(c, (114, 62, 0), (28, 58, 0), (186, 60, 1)); A.nears(28, .6); B_.nears(30, .5); G.nears(46, 1.2)
    def g():
        keys.say('seven of them: the ring is shut'); R.start(); yield from me.stand(9); yield from a_one(c, me); keys.say('blow, bite, back, blow'); me.dir = 'left'; keys.stick(-1, 0); yield from me.stand(3); keys.stick(); yield from a_two(c, me); me.dir = 'right'; c.go(ram(G, me, 30)); yield from wait(17); keys.say('he is hit: they close on what hit him')
        D = foes(c, (-8, 70, 0), (186, 78, 0)); [f.nears(54, 2.2, 12) for f in D]; R.near = 3; yield from me.stand(3); yield from a_through(c, me); keys.say('heavy held: one of the eyes himself'); yield from a_join(c, me, 2, out=lambda: keys.say('and out where he wants')); G.wreck(2, 9, 1); R.stop(); leave(c.foes); yield from rest_home(c, me, 80, 60, n=10)
    return film(c, g())
def b_fight(l):
    c, me = field(l, 56, 60); A, B_, C_, G = foes(c, (96, 61, 0), (122, 76, 0), (124, 48, 0), (196, 62, 1)); [f.nears(34 + 16 * k, .7, (0, 14, -10)[k]) for k, f in enumerate((A, B_, C_))]
    def g():
        c.go(pester(c, (A, B_, C_), 60)); yield from me.stand(10); keys.say('light, light, light: out they go'); yield from b_blow(c, me, 0, 2); yield from b_blow(c, me, 1, 2); yield from b_blow(c, me, 2, 3); [f.nears(40, .5) for f in (A, B_, C_)]; yield from me.stand(6); keys.say('heavy: home, through all that stands between'); G.nears(60, 2.2); yield from b_call(c, me, 30); D = foes(c, (184, 50, 0), (-8, 50, 0)); [f.nears(44, 1.6) for f in D]; keys.say('heavy held: the hunt, all seven behind him'); x0, y0 = me.x, me.y; T = 46
        def way(i): k = (i + 1) / T; k = k * (.45 + .55 * min(1, k * 3)); a = 2.4 - k * math.tau; q = min(1, k * 5); return lerp(x0, 86 + 54 * math.cos(a), q), lerp(y0, 62 + 17 * math.sin(a), q)
        yield from b_hunt(c, me, 3, way, T, LIE); G.wreck(2, 9, 1); leave(c.foes); yield from rest_home(c, me, 56, 60, n=2); keys.say('heavy: home'); yield from b_call(c, me, 30); yield from me.stand(12)
    return film(c, g())
def c_fight(l):
    c, me, e = alone(l, 78, 60, 0, 12); A, B_, G = foes(c, (112, 62, 0), (136, 52, 0), (196, 60, 1)); A.nears(28, .7); B_.nears(45, .7, -6)
    def g():
        keys.say('it follows the smell'); yield from me.stand(10); yield from c_blow(c, me, 0); keys.say('nearer with every blow'); yield from c_blow(c, me, 1); yield from c_blow(c, me, 2); keys.say('heavy: he is gone, it is there'); G.nears(58, 1.4); yield from c_bait(c, me, 1, 25); D = foes(c, (190, 76, 0), (200, 46, 0)); D[0].nears(60, 1.6, 12); D[1].nears(66, 1.6, -12)
        G.way = None; yield from me.go(0, 60 - me.y, 3); me.dir = 'right'; c.go(ram(G, me, 22)); keys.say('light held: back, back, let them come'); keys.stick(-1, 0); yield from c_back(c, me, max(4, me.x - 46)); keys.stick(); [setattr(f, 'way', p) or setattr(f, 'speed', 3) for f, p in zip([G] + D, ((100, 60), (120, 76), (124, 48)))]; keys.say('heavy held: it gets up'); yield from c_rise(c, me, 3, 104); G.wreck(2, 9, 1); keys.say('and is gone'); leave(c.foes); yield from rest_home(c, me, 78, 60, n=10)
    return film(c, g())
SCENES = dict(arms=arms, **{f'{k}_{n}': globals()[f'{k}_{n}'] for k in 'abc' for n in ('light', 'heavy', 'big', 'fight')}); LEVELS = {f'{k}_{n}': v for k in 'abc' for n, v in (('big', (2,)), ('fight', (3,)))}
