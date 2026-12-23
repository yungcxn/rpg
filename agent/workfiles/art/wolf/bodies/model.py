# model.py: the five werewolves, a skeleton each. build(set, level, frame, facing) -> Body, yaw. points (side, forward, up); -side is near facing right
import numpy as np
from sdf import Body, ik, V
S2 = (-1, 1)
def br(i, lag=0): return 0.5 - 0.5 * np.cos((i - lag) / 8 * 2 * np.pi)   # 0 breathed out .. 1 full
def lerp(a, b, t): return tuple(np.array(a, float) * (1 - t) + np.array(b, float) * t)

LV = [1]; FACE = ['down']
SHAG = {1: 0, 2: 3.0, 3: 5.0}
def leg(B, hip, foot, s, r, lv, hock=(-3.2, 4.6), knee=(0, 1, .2), l=(8, 7), out=0.0, mat='leg', g=None):
    g = g or f'leg{s}'; hx, hy, hz = hip; fx, fy, _ = foot
    hk = (fx, fy + hock[0], hock[1]); kn = ik(hip, hk, *l, (s * out + knee[0], knee[1], knee[2]))
    B.cap(hip, kn, r * 1.25, r * .82, mat, g).cap(kn, hk, r * .74, r * .42, mat, g, 1.2).cap(hk, (fx, fy - .4, 1.3), r * .42, r * .42, 'paw', g, 1.0)
    B.cap((fx, fy - .8, 1.0), (fx + s * .3, fy + 1.6, .9), 1.15, 1.1, 'paw', g, 1.0)
    for d in (-.9, .9): B.cap((fx + d + s * .3, fy + 2.0, .8), (fx + d + s * .3, fy + 3.4, .4), .55, .3, 'claw', g, .3)
    if lv > 1:
        for t, o in ((.35, .2), (.8, .0)):
            q = V(*hip) * (1 - t) + kn * t; B.tuft(q + V(s * r * .75, -r * .5, -.3), (s * .55, -.75, -1), SHAG[lv], 1.5, mat, g, 1.2)
        B.tuft(kn * .6 + V(*hk) * .4 + V(s * r * .3, 0, 0), (s * .4, -.5, -1), SHAG[lv] * .7, 1.2, mat, g, 1.0)
    return kn, hk

def ruff(B, sh, s, r, lv, up=0):   # the fur of a shoulder: stands up and out with the levels
    for x, y, z in ((1.0, -.4, .12), (1.0, -.5, -.5)):
        if lv > 1: B.tuft(V(*sh) + V(s * x, y, z) * r * .5, (s * x, y, z), SHAG[lv] * .8 + r * .45, 1.6, 'mane', f'arm{s}', .8)

def hand(B, h, d, s, g, r, n, mat='paw', spread=1.1, down=(0, 0, -1)):
    """a paw at h, fingers run along d, claws n long"""
    d = V(*d); d /= np.linalg.norm(d); h = V(*h); q = np.cross(d, V(0, 1, 0) if abs(d[1]) < .7 else V(0, 0, 1)); q /= np.linalg.norm(q)
    if FACE[0] == 'right' and d[2] < -.7: q = V(0, -d[2], d[1])
    B.cap(h, h + d * r * .8, r, r * .85, mat, g, .8)
    B.stamps.append((h + d * r * 1.25, 'hang' if d[2] < -.7 else 'flat', s))

def arm(B, sh, hd, s, l, r, bend, g=None, mat='arm', fore='fore', fringe=0):
    g = g or f'arm{s}'; e = ik(sh, hd, *l, bend); hd = V(*hd); ruff(B, sh, s, r[0], LV[0])
    B.cap(sh, e, r[0], r[1], mat, g).cap(e, e * .45 + hd * .55, r[1], r[2], fore, g, 1.2).cap(e * .45 + hd * .55, hd, r[2], r[3], fore, g, 1.2)
    if fringe:
        for t in (.0, .33, .66): B.tuft(e * (1 - t) + hd * t + V(s * .5, -.6, 0) * r[2] * .6, (s * .9, -.8, -.75), fringe, 1.25, fore, g)
    return e

class Head:
    """pitch down, yaw to his left (+side), roll; c the skull's middle"""
    def __init__(s, c, pitch=0, yaw=0, roll=0, k=1.0):
        s.c = V(*c); p, w, r = np.radians((pitch, yaw, roll)); s.pitch, s.yaw, s.k = pitch, yaw, k
        f = V(np.sin(w) * np.cos(p), np.cos(w) * np.cos(p), -np.sin(p)); u = V(np.sin(w) * np.sin(p), np.cos(w) * np.sin(p), np.cos(p)); x = np.cross(f, u) * -1
        x = V(np.cos(w), -np.sin(w), 0); s.x, s.f, s.u = x * np.cos(r) + u * np.sin(r), f, u * np.cos(r) - x * np.sin(r)
    def at(s, x, f, u): return tuple(s.c + (s.x * x + s.f * f + s.u * u) * s.k)

def head(B, h, lv, ear=5.0, earback=.5, earout=.45, muz=6.5, cheek=2.2, jaw=0.0, g='head', skull=(3.7, 3.9, 3.3), er=1.35):
    k = h.k; A = h.at
    B.cap(A(0, -1.0, .3), A(0, 1.0, .2), skull[0] * k, skull[0] * .92 * k, 'head', g, 1.2)
    B.cap(A(0, 2.4, -.7), A(0, muz, -1.3), 2.15 * k, 1.5 * k, 'muzzle', g, 1.2)
    B.cap(A(0, 1.5, -2.5 - jaw * .4), A(0, muz - 1.2, -2.7 - jaw), 1.5 * k, .95 * k, 'jaw', g, .5)
    B.cap(A(0, muz + .7, -.7), A(0, muz + 1.0, -.9), .95 * k, .85 * k, 'nose', g, .2)
    for s in S2:
        B.tuft(A(s * 2.7, .2, -1.4), h.x * s * .9 - h.u * .8 - h.f * .5, cheek, 1.5, 'cheek', g)
        B.cap(A(s * 1.3, 2.7, 1.45), A(s * 2.9, 1.9, 2.0), .75 * k, .6 * k, 'brow', g, .5)

def tail(B, a, pts, r, mat='tail', g='tail'):
    q = a
    for i, p in enumerate(pts):
        th = (.8, 1.1, 1.35)[LV[0] - 1]; B.cap(q, p, r[i] * th, r[i + 1] * (1 if i else th), mat if i < len(pts) - 1 else 'tailtip', g, 1.4); q = p

def mane(B, line, dirs, n, r, mat='mane', g='body'):
    for p, d in zip(line, dirs): B.tuft(p, d, n, r, mat, g, 1.0)

def a(B, lv, i, f):   # on the knuckles: the shoulders are the highest point, the head hangs before them, the back falls to low hips
    m = (-.7, .3, 1.3)[lv - 1]; b = br(i); t = br(i, 1.5); up = b * .9; w = 6.6 + m * 1.0
    B.ell((0, -6.6, 11.4), (3.3 + m * .4, 3.2 + m * .2, 3.2), 'haunch').cap((0, -5.6, 12.6), (0, -1.2, 18.4 + up), 2.5 + m * .2, 3.8 + m * .3, 'body', k=2.2)
    B.ell((0, .6, 20.6 + m * .5 + up), (w - .8, 4.6 + m * .5, 5.0 + m * .4), 'body', k=2.5)
    for s in S2:
        leg(B, (s * 2.9, -6.4, 10.6), (s * (4.4 + m * .3), -6.6 + s * 1.0, 0), s, 2.5 + m * .4, lv, hock=(-3.0, 3.8), l=(6, 6))
        sh = (s * w, 1.8, 19.6 + m * .5 + up); hd = (s * (w + 2.4), 7.2 + s * 2.2, 2.4)
        arm(B, sh, hd, s, (9.4, 10.4), (2.8 + m * .5, 2.0 + m * .3, 2.7 + m * .6, 1.9 + m * .3), (s * .9, -1, .1), fringe=(0, 2.0, 3.2)[lv - 1])
        hand(B, (hd[0], hd[1] + .2, 1.9), (0, .8, -.35), s, f'arm{s}', 1.7 + m * .25, 1.8 + m * .5)
    for j, (y, z) in enumerate(((1.6, 24.6), (-2.0, 22.8), (-5.0, 18.0))):
        n = (.8, 3.6, 6.2)[lv - 1]; B.tuft((0, y - m * .6, z - .8 + m * .5 + up), (0, -1, .75 + .12 * t), n, 2.1, 'mane', 'body', 1.2)
        for s in S2:
            if lv > 1: B.tuft((s * 3.4, y, z - 1.8 + up), (s * .7, -1, .7), n * .7, 1.9, 'mane', 'body', 1.0)
    tail(B, (0, -8.4, 12.8), ((s_ := 0.6 * t, -12.0, 10.6), (s_ * 2, -14.2 - m * .4, 5.0)), (1.2 + m * .3, 1.6 + m * .4, .3))
    h = Head((0, 6.0, 21.4 + (b > .4)), 26, 0)
    B.cap((0, 2.5, 20.5 + up), h.at(0, -1.4, -.2), 3.8 + m * .4, 3.2 + m * .2, 'mane', 'head', 1.6)
    return h

def b_(B, lv, i, f):   # upright and broad, the head low between the shoulders, arms spread and ready
    m = (-.7, .3, 1.3)[lv - 1]; b = br(i); t = br(i, 1.5); up = b * .9; w = 6.5 + m * 1.0
    B.ell((0, -3.6, 14.0), (3.5 + m * .4, 3.2, 3.2), 'haunch').cap((0, -3.2, 15.8), (0, -.4, 20 + up), 2.9 + m * .2, 4.2, 'body', k=2.5)
    B.ell((0, .8, 22.4 + up), (w, 4.4 + m * .4, 4.9 + m * .3), 'body', k=2.5)
    for s in S2:
        leg(B, (s * 2.9, -3.2, 13.4), (s * (5.4 + m * .4), -.4 + s * 2.6, 0), s, 2.8 + m * .6, lv, hock=(-3.8, 4.4), out=.45, l=(7.4, 7.4))
        hx = s * (w + 2.5); sh = (s * w, 1.0, 22.8 + up)
        arm(B, sh, (hx, 7.4 + s * 2.0, 10.6 + up * .6), s, (8.4, 9.2), (2.9 + m * .5, 2.1 + m * .3, 2.6 + m * .5, 1.8), (s * 1.0, -.8, .1), fringe=(0, 1.8, 3.2)[lv - 1])
        hand(B, (hx, 7.9 + s * 2.0, 9.8 + up * .6), (-s * .1, .6, -1), s, f'arm{s}', 1.7 + m * .3, 2.4 + m * .8)
        for j in range(3): 
            if lv > 1: B.tuft((s * (2.2 + j * 2.0), -.6, 25.6 - j * 1.1 + up), (s * (.35 + j * .3), -.75, .8), 1.8 + m * 2.0, 1.7, 'mane', 'body', 1.0)
    B.tuft((0, -2.2, 25.4 + up), (0, -1, .6), 2.8 + m * 3.0, 2.2, 'mane'); B.tuft((0, -3.0, 21.4 + up), (0, -1, .3), 2.4 + m * 2.4, 2.7, 'mane')
    tail(B, (0, -6.2, 14.4), ((.4 + t * .5, -10.2, 12.2), (.6 + t, -12.4 - m * .4, 6.4)), (1.2, 1.6 + m * .4, .3))
    h = Head((0, 7.0, 25.6 + (b > .4)), 20, 0)
    B.cap((0, 1.5, 24 + up), h.at(0, -1, -.3), 4.2 + m * .5, 3.5 + m * .3, 'mane', 'head', 1.6)
    return h

def c(B, lv, i, f):   # lean and tall, a stalker: bent long trunk, thin arms with long claws, one reaches out
    m = (-.7, .3, 1.3)[lv - 1]; b = br(i); t = br(i, 1.5); up = b * .8; w = 5.4 + m * 1.0
    B.ell((0, -3.4, 16.4), (2.9 + m * .3, 2.9, 2.9), 'haunch').cap((0, -3.0, 18), (0, -.6, 22 + up), 2.2 + m * .2, 3.3 + m * .3, 'body', k=2.0)
    B.ell((0, .4, 24.6 + up), (w - .6, 3.7 + m * .4, 4.2 + m * .3), 'body', k=2.2, pitch=-20)
    for s in S2:
        st = 2.6 * s   # near leg back, far leg forward
        leg(B, (s * 2.4, -2.8, 15.6), (s * (3.6 + m * .3), -1.0 + st, 0), s, 2.2 + m * .4, lv, hock=(-3.8, 5.4), out=.15, l=(8.2, 8))
        sh = (s * w, 1.2, 26.4 + up)
        hd = (s * (w + 2.2), 5.4, 8.6 + up * .4) if s < 0 else (s * (w + 2.6), 11.2, 13.0 + up)
        arm(B, sh, hd, s, (9.6, 10.6), (2.1 + m * .4, 1.5 + m * .2, 1.8 + m * .4, 1.3), (s * .6, -1, -.1), fringe=(0, 2.0, 3.6)[lv - 1])
        hand(B, hd, (0, .5, -1) if s < 0 else (0, 1, -.45), s, f'arm{s}', 1.45 + m * .2, 3.0 + m * 1.0)
    for j, (y, z) in enumerate(((0.5, 29.0), (-2.4, 26.6), (-3.8, 23.0))):
        B.tuft((0, y, z - 1.4 + up), (0, -1, .5 + .15 * t), (.8, 3.8, 6.8)[lv - 1], 1.9, 'mane')
    tail(B, (0, -5.4, 16.8), ((-.4, -8.6, 13.0), (-.6 - t, -9.6 - m, 7.4)), (1.1, 1.5 + m * .6, .5))
    h = Head((0, 7.0, 27.2 + (b > .4)), 14, 0, k=.95)
    B.cap((0, 1.0, 26.4 + up), h.at(0, -1.2, -.4), 3.1 + m * .6, 2.9 + m * .4, 'mane', 'head', 1.6)
    return h

def d(B, lv, i, f):   # on all fours, half risen: one hand on the ground, one lifted to strike
    m = (-.7, .3, 1.3)[lv - 1]; b = br(i); t = br(i, 1.5); up = b * .9; w = 6.0 + m * 1.2
    B.ell((0, -7.4, 12.2), (3.7 + m * .5, 3.5 + m * .3, 3.8 + m * .3), 'haunch').cap((0, -6, 13), (0, -1, 17 + up), 3.3, 4.2 + m * .3, 'body', k=2.5)
    B.ell((0, 1.8, 18.4 + up), (w, 4.8 + m * .5, 4.9 + m * .4), 'body', k=2.5, pitch=-25)
    for s in S2:
        leg(B, (s * 3.4, -7.2, 11.2), (s * (5.2 + m * .4), -5.4 + s * 1.4, 0), s, 2.7 + m * .5, lv, hock=(-4.4, 4.0), out=.5, l=(6.6, 6.8))
        sh = (s * w, 3.0, 18.6 + up)
        if s < 0:
            hd = (s * (w + 2.0), 6.0, 2.4); arm(B, sh, hd, s, (8.4, 9.4), (2.7 + m * .4, 2.0 + m * .3, 2.5 + m * .5, 1.7), (s * .8, -1, .2), fringe=(0, 2.0, 3.2)[lv - 1])
            hand(B, (hd[0], hd[1] + .3, 1.8), (0, 1, -.3), s, f'arm{s}', 1.7 + m * .2, 2.0 + m * .5)
        else:
            hd = (s * (w + 1.4), 12.0, 10.4 + up * 1.4); arm(B, sh, hd, s, (8.0, 8.8), (2.6 + m * .4, 2.0 + m * .3, 2.4 + m * .4, 1.6), (s * .8, -.3, -1), fringe=(0, 1.8, 3)[lv - 1])
            hand(B, hd, (0, .5, -1), s, f'arm{s}', 1.6 + m * .2, 2.4 + m * .6)
    for j, (y, z) in enumerate(((2.6, 23.4), (-1.0, 21.8), (-4.8, 18.2))):
        B.tuft((0, y, z - 1.4 + up), (0, -1, .7 + .15 * t), (.8, 3.8, 6.8)[lv - 1], 2.0, 'mane')
        for s in S2:
            if lv > 1: B.tuft((s * 3.2, y, z - 2.4 + up), (s * .9, -.8, .6), 1.8 + m * 2, 1.8, 'mane')
    tail(B, (0, -9.6, 14.4), ((.6 * t, -13.0, 11.8 + t * .4), (1.0 * t, -14.4 - m * .2, 5.6 + t)), (1.2, 1.6 + m * .45, .3))
    h = Head((0, 5.2, 23.2 + (b > .4)), 18, 0)
    B.cap((0, 3.0, 20 + up), h.at(0, -1, -.4), 3.8 + m * .5, 3.4 + m * .3, 'mane', 'head', 1.6)
    return h

def e(B, lv, i, f):   # the great arm: he leans on one huge forearm, the other claw drawn to the chest
    m = (-.7, .3, 1.3)[lv - 1]; b = br(i); t = br(i, 1.5); up = b * .8; w = 6.4 + m * .9
    B.ell((1.4, -3.0, 13.2), (3.4 + m * .4, 3.4, 3.2), 'haunch').cap((1.0, -2.6, 15), (-.4, 0, 19.6 + up), 2.9 + m * .2, 4.1, 'body', k=2.5)
    B.ell((-1.0, 1.0, 21.4 + up), (w - .4, 4.4 + m * .4, 4.8 + m * .4), 'body', k=2.5, pitch=-15, roll=14)
    for s in S2: leg(B, (1.4 + s * 2.8, -2.6, 12.6), (1.6 + s * 4.6, -.6 + s * 1.8, 0), s, 2.7 + m * .5, lv, hock=(-3.8, 4.2), out=.4, l=(7, 7))
    sh = (-w - 1.0, 2.0, 23.6 + up); hd = (-w - 2.2 - (.7 - m) * .4, 8.4, 5.6)
    arm(B, sh, hd, -1, (11.0, 12), (3.3 + m * .6, 2.5 + m * .4, 3.8 + m * .7, 2.2 + m * .3), (-1.2, -.9, .1), fringe=(1.5, 2.8, 4.2)[lv - 1])
    hand(B, (hd[0], hd[1] + .8, 4.4), (0, .8, -.6), -1, 'arm-1', 2.3 + m * .35, 3.0 + m * .8)
    sh = (w - .4, 1.6, 21.4 + up); hd = (w + 3.0, 7.0 if f == 'down' else 3.0, 15.6 + up * 1.3)
    arm(B, sh, hd, 1, (7.0, 7.2), (2.2 + m * .2, 1.7, 1.9 + m * .3, 1.3), (1, -.5, -1.2)); hand(B, hd, (.1, .5, -1), 1, 'arm1', 1.45 + m * .1, 2.4 + m * .5)
    for j, (x, y, z) in enumerate(((-3, 0, 26.0), (-1.6, -3.0, 23.4), (0, -3.8, 19.4))):
        B.tuft((x, y, z - 1.4 + up), (-.35, -1, .7 + .15 * t), (1.0, 3.8, 6.4)[lv - 1], 2.0, 'mane')
        if lv > 1: B.tuft((x - 3, y, z - 2.0 + up), (-.9, -.7, .9), 1.6 + m * 2, 1.9, 'mane')
    tail(B, (1.6, -5.6, 13.6), ((3.0 + .5 * t, -9.0, 11.2), (4.4 + t, -11.6 - m * .6, 6.0)), (1.2, 1.8 + m * .5, .5))
    h = Head((2.0, 6.4, 24.6 + (b > .4)), 20, 0)
    B.cap((0, 2.0, 22.4 + up), h.at(0, -1, -.4), 3.9 + m * .5, 3.4 + m * .3, 'mane', 'head', 1.6)
    return h

SETS = dict(a=a, b=b_, c=c, d=d, e=e)
YAW = {'down': 0, 'right': 90}
def build(s, lv, i, f):
    LV[0] = lv; FACE[0] = f; B = Body(); h = SETS[s](B, lv, i, f); q = LONG.get(s, 1); h.c[1] *= q
    for p in B.p:
        p[1][1] *= q
        if p[0] == 'c': p[2][1] *= q
    head(B, h, lv, **HEADS.get(s, {})); return B, YAW[f] + TURN.get((s, f), 0), h
HEADS = {}
LONG = dict(a=.94, b=.92, c=.92, d=.87)   # how long he stands, forward and back
TURN = {('b', 'right'): -14}
SHIFT = {("a","down"):(0,-1),("a","right"):(0,-1),("b","down"):(0,-1),("b","right"):(0,-1),("c","down"):(0,-1),("c","right"):(0,-1),("d","down"):(0,-1),("d","right"):(0,-1),("e","down"):(0,-1),("e","right"):(0,-1)}
