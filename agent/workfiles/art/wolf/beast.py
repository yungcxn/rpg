# beast.py: the werewolf as a puppet of his picked body (bodies/, set d On the Prowl): at rest he is the pick px for px; posed, turned
# to any side, reared up, jaws open, with things in 3d in his hands, teeth or back. every scene of his weapons draws him through cell()
# axes: (out to his LEFT +, forward, up) in px, feet at 0. his RIGHT hand is the near one while he faces right. a frame's px are
# {(x, y): letter} round his feet: x right, y down (up is negative)
import functools, math, os, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, 'bodies')]
import numpy as np
import sdf, face, coat, model
from sdf import Body, ik, V
YAW = dict(down=0, right=90, up=180, left=270)
BREATH = [.5 - .5 * math.cos(i / 8 * math.tau) for i in range(8)]
MM = (-.7, .3, 1.3)
RISES = 0                                            # game.py: over how many degrees of tilt his back comes up behind his crown; 0: all at 8, as in the picked clips
COAT = 0                                             # game.py: his body's level where it is not the weapon's
LOOK = None                                          # levels.py, his levels 2 and 3, set by scene.py; None: the first pick's blue ones
class Form:                                          # what a level is made of: body, coat, claw: which picked level (1 2 3) they come from; m his bulk (level 1 -.7, 2 .3, 3 1.3)
    def __init__(s, body, m=None, coat=None, claw=None): s.body, s.m, s.coat, s.claw = body, MM[body - 1] if m is None else m, coat or body, claw or body
def form(lv): return LOOK.FORM[lv] if LOOK and lv > 1 else Form(lv)
def hook(name, lv): return getattr(LOOK, name, None) if LOOK and lv > 1 else None
class Pose:
    """hip, chest, head (out, fwd, up): shifts from rest. tilt: degrees the trunk turns about the hip, - rears up, + nose down. roll: the
    trunk's lean to his left. twist: degrees the shoulders turn, + his right shoulder forward. pitch: the head, - looks up. look: degrees
    the head turns to his left. jaw 0 to 1. mane 0 flat, 1 as at rest, 2 on end. tail (up, aside) shifts of its end. rh, lh: right and
    left hand (out from the middle, fwd, up), None at rest; rd, ld: where the fingers point (out, fwd, up) or None (along the arm).
    rf, lf: feet (out, fwd, up), None at rest. spin: degrees he is turned off his facing. squat: px the hip sinks. wave: levels.py, where the swell of his back is"""
    F = dict(hip=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), tilt=0, roll=0, twist=0, pitch=0, look=0, jaw=0, mane=1, tail=(0, 0), rh=None, lh=None, rd=None, ld=None, rf=None, lf=None, spin=0, squat=0, wave=())
    HOME = dict(rh=(6.6, 6.0, 2.4), lh=(6.0, 12.0, 10.4), rd=(0, 1, -.3), ld=(0, .5, -1), rf=(5.0, -6.8, 0), lf=(5.0, -4.0, 0))
    def __init__(s, base=None, **k):
        for n, v in Pose.F.items(): setattr(s, n, k.get(n, getattr(base, n) if base else v))
        bad = set(k) - set(Pose.F); assert not bad, f'no such part of a pose: {bad}'
    def mix(s, o, k):
        out = Pose()
        for n in Pose.F:
            a, b = getattr(s, n), getattr(o, n)
            if a is None and b is None: continue
            if n == 'wave': out.wave = a; continue
            a, b = (Pose.HOME[n] if q is None else q for q in (a, b))
            if n in ('rh', 'lh'): setattr(out, n, swung(a, b, k)); continue
            setattr(out, n, tuple(x + (y - x) * k for x, y in zip(a, b)) if isinstance(a, tuple) else a + (b - a) * k)
        return out
    def key(s): return tuple(v if n == 'wave' else tuple(round(q * 4) / 4 if abs(q) > 1.01 else round(q * 16) / 16 for q in v) if isinstance(v, tuple) else None if v is None else round(v * 8) / 8 for n in Pose.F for v in (getattr(s, n),))
def swung(a, b, k):                                  # a hand goes round its shoulder, not through the chest
    o = np.array((4.6, 3., 18.6)); p, q = np.array(a) - o, np.array(b) - o; m, n = np.linalg.norm(p), np.linalg.norm(q); c = float(np.clip(p @ q / max(m * n, 1e-6), -1, 1)); w = math.acos(c)
    if w < .5 or w > 3.0: return tuple(np.array(a) * (1 - k) + np.array(b) * k)
    d = (p / m * math.sin((1 - k) * w) + q / n * math.sin(k * w)) / math.sin(w); return tuple(o + d * (m + (n - m) * k))
def turn2(y, z, deg):                                # + tips forward and down
    a = math.radians(deg); return y * math.cos(a) + z * math.sin(a), -y * math.sin(a) + z * math.cos(a)
class Frame: pass                                    # where things are in one pose: rh lh rs ls re le mouth nape back[3] tail head(Head) and axes
def limbfoot(B, hip, foot, s, r, lv):
    fx, fy, fz = foot; g = f'leg{s}'; hk = V(fx, fy - 4.4 + min(1.4, fz * .3), 4.0 + fz); hip = V(*hip); d = np.linalg.norm(hk - hip)
    if d > 13.2: hk = hip + (hk - hip) * 13.2 / d
    kn = ik(hip, hk, 6.6, 6.8, (s * .5, 1, .2)); toe = V(fx, fy, fz) if d <= 13.2 else hk + V(0, 4.0, -3.6); fx, fy, fz = toe
    B.cap(hip, kn, r * 1.25, r * .82, 'leg', g).cap(kn, hk, r * .74, r * .42, 'leg', g, 1.2).cap(hk, (fx, fy - .4, 1.3 + fz), r * .42, r * .42, 'paw', g, 1.0)
    B.cap((fx, fy - .8, 1.0 + fz), (fx + s * .3, fy + 1.6, .9 + fz), 1.15, 1.1, 'paw', g, 1.0)
    for q in (-.9, .9): B.cap((fx + q + s * .3, fy + 2.0, .8 + fz), (fx + q + s * .3, fy + 3.4, .4 + fz), .55, .3, 'claw', g, .3)
    if lv > 1:
        for t, o in ((.35, .2), (.8, 0)): B.tuft(hip * (1 - t) + kn * t + V(s * r * .75, -r * .5, -.3), (s * .55, -.75, -1), model.SHAG[lv], 1.5, 'leg', g, 1.2)
        B.tuft(kn * .6 + hk * .4 + V(s * r * .3, 0, 0), (s * .4, -.5, -1), model.SHAG[lv] * .7, 1.2, 'leg', g, 1.0)
def tail(B, a, pts, r, *k, own=model.tail):    # a raised tail streams out behind him, at rest it hangs as it did
    m, e = pts; u = e[2] - a[2] + 7.6
    if u > 0: o = min(6, u * 1.5); m, e = (m[0], m[1] - o * .45, m[2] + .3), (e[0], e[1] - o, e[2] + o * .1)
    return own(B, a, (m, e), r, *k)
model.tail = tail
def skeleton(lv, i, P, f):
    """the body of one pose, bodies/model.py d() with free joints"""
    level = lv; m = form(lv).m; lv = form(lv).body; model.LV[0] = lv; model.FACE[0] = f; B = Body(); F = Frame(); b = BREATH[i % 8]; t = .5 - .5 * math.cos((i - 1.5) / 8 * math.tau); up = b * .9; w = 6.0 + m * 1.2
    H = V(P.hip[0], P.hip[1], P.hip[2] - P.squat); hc = V(0, -7.4, 12.2) + H; c0 = V(P.chest[0], P.chest[1], P.chest[2] - P.squat * .55)
    def T(p):                                        # a point of the trunk, tilted about the hip, rolled, twisted about the chest
        x, y, z = p; a = math.radians(P.twist); q = max(0, min(1, (y + 7) / 9)); y, z = y + 7.4, z - 12.2
        x, y = x * math.cos(a * q) + (y - 9.2) * math.sin(a * q) * .35, y - x * math.sin(-a * q) * 1.0
        if P.roll: r = math.radians(P.roll) * q; x, z = x * math.cos(r) + z * math.sin(r), z * math.cos(r) - x * math.sin(r)
        y, z = turn2(y, z, P.tilt); return V(x, y - 7.4, z + 12.2) + H * (1 - q) + (c0 + V(H[0], H[1], P.hip[2]) * .6) * q
    D = lambda d: V(d[0], *turn2(d[1], d[2], P.tilt)); mane = P.mane
    B.ell(hc, (3.7 + m * .5, 3.5 + m * .3, 3.8 + m * .3), 'haunch').cap(T((0, -6, 13)), T((0, -1, 17 + up)), 3.3, 4.2 + m * .3, 'body', k=2.5)
    B.ell(T((0, 1.8, 18.4 + up)), (w, 4.8 + m * .5, 4.9 + m * .4), 'body', k=2.5, pitch=-25 - P.tilt, roll=P.roll)
    feet = {}
    for s, own in ((-1, P.rf), (1, P.lf)):
        o, y, z = own or (5.2, -5.4 + s * 1.4, 0); limbfoot(B, hc + V(s * 3.4, .2, -1.0), (s * (o + m * .4), y, z), s, 2.7 + m * .5, lv)
        sh = T((s * w, 3.0, 18.6 + up)); own, d = (P.rh, P.rd) if s < 0 else (P.lh, P.ld)
        if s < 0: hd = V(s * (w + 2.0), 6.0, 2.4) if own is None else V(s * (own[0] + 1.4 + m * 1.2), own[1], own[2]); L, R, bend, fr = (8.4, 9.4), (2.7 + m * .4, 2.0 + m * .3, 2.5 + m * .5, 1.7), (s * .8, -1, .2), (0, 2.0, 3.2)[lv - 1]
        else: hd = V(s * (w + 1.4), 12.0, 10.4 + up * 1.4) if own is None else V(s * (own[0] + 1.4 + m * 1.2), own[1], own[2]); L, R, bend, fr = (8.0, 8.8), (2.6 + m * .4, 2.0 + m * .3, 2.4 + m * .4, 1.6), (s * .8, -.3, -1), (0, 1.8, 3)[lv - 1]
        if own is not None:
            L = (8.6, 9.6); q = hd - sh; n = np.linalg.norm(q); hd = sh + q * min(1, 17.8 / max(n, .1)); bend = (s * .9, -.9, .1 if hd[2] < sh[2] else -.5)
        e = model.arm(B, sh, hd, s, L, R, bend, fringe=fr)
        if own is None: d = (0, 1, -.3) if s < 0 else (0, .5, -1); at = V(hd[0], hd[1] + .3, 1.8) if s < 0 else hd
        else: q = hd - V(*e); q = q / (np.linalg.norm(q) + 1e-6); at = hd; d = (s * d[0], d[1], d[2]) if d else tuple(q)
        n0 = len(B.stamps); model.hand(B, at, d, s, f'arm{s}', (1.7 if s < 0 else 1.6) + m * .2, 2)
        p, kind, _ = B.stamps[n0]; B.stamps[n0] = (p, kind, s, V(*d) / np.linalg.norm(d), own is None)
        setattr(F, 'rh' if s < 0 else 'lh', V(*at)); setattr(F, 'rs' if s < 0 else 'ls', sh); setattr(F, 're' if s < 0 else 'le', V(*e))
    F.back = []
    for y, z in ((2.6, 23.4), (-1.0, 21.8), (-4.8, 18.2)):
        q = T((0, y, z - 1.4 + up)); F.back.append(q); B.tuft(q, D((0, -1, .7 + .15 * t + (mane - 1) * .9)), (.8, 3.8, 6.8)[lv - 1] * (.55 + .45 * mane) + max(0, mane - 1) * 2.2, 2.0, 'mane')
        for s in (-1, 1):
            if lv > 1 or mane > 1.3: B.tuft(T((s * 3.2, y, z - 2.4 + up)), D((s * .9, -.8, .6 + (mane - 1) * .8)), (1.8 + m * 2) * (.55 + .45 * mane) + max(0, mane - 1) * 1.8, 1.8, 'mane')
    u, a = P.tail; hx = H * 1.0; B_ = lambda x, y, z: V(x, y, z) + hx
    model.tail(B, B_(0, -9.6, 14.4), (B_(.6 * t + a * .4, -13.0 - max(0, u) * .1, 11.8 + t * .4 + u * .6), B_(1.0 * t + a, -14.4 - m * .2 - max(0, u) * .15, 5.6 + t + u)), (1.2, 1.6 + m * .45, .3))
    F.tail = B_(1.0 * t + a, -14.4, 5.6 + t + u)
    hp = T((0, 5.2, 23.2 + (b > .4))); hp = V(hp[0] + P.head[0], hp[1] + P.head[1], hp[2] + P.head[2]); h = model.Head(tuple(hp), 18 + P.pitch, P.look)
    B.cap(T((0, 3.0, 20 + up)), h.at(0, -1, -.4), 3.8 + m * .5, 3.4 + m * .3, 'mane', 'head', 1.6); F.head = h; F.nape = T((0, 1.0, 23 + up)); F.T = T; F.D = D; F.m = m; F.w = w; F.i = i
    F.mouth = V(*h.at(0, 6.4, -2.0)); F.hip = hc
    if (g := hook('mass', level)): g(B, F, level, i, P)
    return B, F
Q = .87                                              # how long he stands, forward and back
def flatten(B, F):                                   # the picked body's own shortening, once all is in
    for p in B.p:
        p[1][1] *= Q
        if p[0] == 'c': p[2][1] *= Q
    F.head.c[1] *= Q
    for n in ('rh', 'lh', 'rs', 'ls', 're', 'le', 'mouth', 'nape', 'tail'): getattr(F, n)[1] *= Q
    for q in F.back: q[1] *= Q
CW, CH, FX, FY = 120, 96, 60, 78                     # the canvas and the feet on it
def outward(level, F, P):                            # how much further out than his own level's body stands the one he has: fn(place, way) -> px along the way. his back at rest counts, a crest running by lifts nothing
    def hide(lv): B, G = skeleton(lv, F.i, Pose(P, wave=(0, 0)), 'down'); flatten(B, G); g = B.g['body']; return [(*p[:6], 0, p[7]) for p in B.p if p[6] == g]
    his, like = hide(COAT), hide(level); T = np.arange(0, 18, .25, np.float32)
    def far(p, d): way = V(*p) + T[:, None] * (V(*d) / np.linalg.norm(d)); a, b = (max(T[sdf.dist(B, 1, way)[0][0] < 0], default=0) for B in (his, like)); return max(0., float(a - b))
    return far
def hands(facing, level, P, i=0):                    # only where the hands and the mouth are on the screen: cheap, for paths between frames
    yaw = round((YAW[facing] + P.spin) % 360 / 5) * 5 % 360; B, F = skeleton(level, i, P, 'right'); flatten(B, F); return {n: screen(getattr(F, n), yaw)[:2] for n in ('rh', 'lh', 'mouth')}
def screen(p, yaw):                                  # a point -> px round his feet, and how near to us
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); vx, vy = p[0] * c + p[1] * s, p[1] * c - p[0] * s; return vx, 1 - p[2] + vy * .25, vy
SS, T_, L_ = 3, .25, sdf.L
def render(B, yaw):
    """sdf.render on a canvas of our own, only the rays that can meet the body, foreshortened the same"""
    pr, ng = B.p, len(B.g); c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); n = SS; lo, hi = [9e9, 9e9], [-9e9, -9e9]; near = -99; far = 99
    for p in pr:
        for q, r in (((p[1], p[3]), (p[2], p[4])) if p[0] == 'c' else ((p[1], max(p[2])),)):
            x, y, v = screen(q, yaw); r += 1; lo = [min(lo[0], x - r), min(lo[1], y - r)]; hi = [max(hi[0], x + r), max(hi[1], y + r)]; near = max(near, v + r); far = min(far, v - r)
    x0, y0 = max(0, int(lo[0] + FX)), max(0, int(lo[1] + FY)); x1, y1 = min(CW, int(hi[0] + FX) + 2), min(CH, int(hi[1] + FY) + 2); W, H = x1 - x0, y1 - y0
    ys, xs = np.mgrid[0:H * n, 0:W * n]; sx = ((xs + .5) / n + x0).ravel().astype(np.float32); sy = ((ys + .5) / n + y0).ravel().astype(np.float32)
    ch = lambda vx, vy, z: np.stack([vx * c - vy * s, vx * s + vy * c, z], 1).astype(np.float32); t = np.full(len(sx), near + 1, np.float32); live = np.arange(len(sx)); hit = np.zeros(len(sx), bool); ln = math.sqrt(1 + T_ * T_)
    at = lambda i, t: ch(sx[i] - FX, t, FY - sy[i] + t * T_)
    for _ in range(40):
        d = sdf.dist(pr, ng, at(live, t[live]))[0].min(0); h = d < .05; hit[live[h]] = True; t[live] -= np.maximum(d, .05) / ln * .92; live = live[~h & (t[live] > far - 1)]
        if not len(live): break
    I = np.nonzero(hit)[0]; P = at(I, t[I]); D, M = sdf.dist(pr, ng, P); g = D.argmin(0); m = M[g, np.arange(len(I))]; N = np.zeros_like(P); R = np.arange(len(I))
    for q in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)): N += V(*q) * sdf.dist(pr, ng, P + V(*q) * .35)[0][g, R][:, None]
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-6; Lc = V(L_[0] * c - L_[1] * s, L_[0] * s + L_[1] * c, L_[2]); v = N @ Lc; lit = np.ones(len(I), bool)
    for d in (1.5, 2.5, 3.5, 5, 7, 9):
        w = np.nonzero(lit)[0]
        if len(w): lit[w] = sdf.dist(pr, ng, P[w] + N[w] * .5 + Lc * d)[0].min(0) > 0
    v = np.where(lit, v, np.minimum(v, .12)); cells = {}
    px, py = (sx[I] - .001).astype(int), (sy[I] - .001).astype(int); key = py * CW + px; order = np.argsort(key, kind='stable'); cut = np.nonzero(np.diff(key[order], prepend=-1))[0]
    for j, a in enumerate(cut):
        w = order[a:cut[j + 1] if j + 1 < len(cut) else len(order)]
        if len(w) < (n * n + 1) // 2: continue
        k = np.bincount(g[w]).argmax(); w = w[g[w] == k]; q = np.bincount(m[w]).argmax(); cells[int(px[w[0]]), int(py[w[0]])] = (float(v[w].mean()), int(q), int(k), float(t[I][w].mean()), P[w].mean(0))
    return cells
TONES = {}                                           # a prop's material -> (ramp dark to light, thresholds)
def mat(name, ramp, *at): TONES[name] = (ramp, at or tuple((j + 1) / len(ramp) * .8 for j in range(len(ramp) - 1)))
def rest_point(p, r, q):                             # the same place on the body at rest: his colours stay on the fur
    if p[0] == 'c': ba = p[2] - p[1]; h = float(np.clip((q - p[1]) @ ba / max(ba @ ba, 1e-6), 0, 1)); return r[1] + (r[2] - r[1]) * h + (q - p[1] - ba * h)
    return r[1] + (q - p[1])
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
def around(g): return [(x + a, y + b) for x, y in g for a, b in N4]
def inked(px):
    o = dict(px)
    for (x, y), c in px.items():
        if c != 'k':
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): o.setdefault(q, 'k')
    xs = [x for x, _ in o]; ys = [y for _, y in o]
    for x in range(min(xs), max(xs) + 1):
        for y in range(min(ys), max(ys) + 1):
            if (x, y) not in o and all((x + a, y + b) in o for a, b in N4): o[x, y] = 'k'
    return o
# ---- the drawn heads. letters E D P Q: ear and crown, lit and dark, in the coat of the level
F0, S0 = list(face.F), face.cut(face.S); F0[4] = 'kEiiEkuuukDiiDk'; top = lambda g, n: g[:n]
S_OPEN = [r.ljust(18, '.') for r in S0[:13]] + ['..QwwwwkkWkWkkWkK.', '..wwwwkrrkkkkkk...', '..wwwwkwrrrk......', '...wwwwkrrrrkk....', '...kwwwwkrrrWkWk..', '....kwwwwkkkkWk...', '.....kkwwwwwwk....', '.......kkkkkk.....']
F_OPEN = F0[:12] + ['kuuwkuuuuwkwwwk', '.kwwkukkkwkwwk.', '..kwkkknkkkwk..', '..kwWkkkkkWkk..', '..kwkWkkkWkwk..', '..kwkrrrrrkwk..', '...kwkrrrkwk...', '...kwWkkkWwk...', '....kkwwwkk....', '......kkk......']
BACK = [r.replace('i', 'E').replace('kuuuk', 'kPPQk') for r in F0[:7]] + ['.kPPPPPPPPQQQk.', 'kPPPPPPPPPPQQQk', 'kPPQPPPPPPPPQQk', 'kPPQQPPPPQPPQQk', '.PPPQPPPQQPQQQ.', '.PPPPPPPQPPQQ..', '..QP.PPQP.QQ...', '...Q..PQ..Q....', '......Q........']   # fur down the nape, no ball
def spr(px): return {(x * 3 + a, y * 3 + b): c for (x, y), c in px.items() for a in range(3) for b in range(3)}
def rotated(px, deg):                                # turned round 0,0: enlarged by the scale3x rule, turned, the middle px kept
    if not deg: return px
    g = lambda x, y: px.get((x, y), '.'); big = {}
    for x, y in {(x + a, y + b) for x, y in px for a in (-1, 0, 1) for b in (-1, 0, 1)}:
        E_, B_, D_, F_, H_ = g(x, y), g(x, y - 1), g(x - 1, y), g(x + 1, y), g(x, y + 1); o = [[E_] * 3 for _ in range(3)]
        if B_ != H_ and D_ != F_: o[0][0], o[0][2], o[2][0], o[2][2] = (D_ if D_ == B_ else E_), (F_ if B_ == F_ else E_), (D_ if D_ == H_ else E_), (F_ if H_ == F_ else E_)
        for b in range(3):
            for a in range(3):
                if o[b][a] != '.': big[x * 3 + a, y * 3 + b] = o[b][a]
    t = math.radians(deg); u, v = math.cos(t), math.sin(t); xs = [x * u - y * v for x, y in px]; ys = [x * v + y * u for x, y in px]; out = {}
    for x in range(math.floor(min(xs)) - 1, math.ceil(max(xs)) + 2):
        for y in range(math.floor(min(ys)) - 1, math.ceil(max(ys)) + 2):
            c = big.get((round((x * u + y * v) * 3 + 1), round((-x * v + y * u) * 3 + 1)))
            if c: out[x, y] = c
    return out
@functools.lru_cache(maxsize=None)
def headpx(view, jaw, deg, lv=1, st=()):
    """view front side back; -> px round the skull's middle"""
    if view == 'front': g, ax, ay = (F_OPEN if jaw > 1 else F0), 7, 8; g = g[:17] + [''.join('k' if c != '.' else c for c in g[16])] + g[17:] if jaw == 1 else g
    elif view == 'back': g, ax, ay = BACK, 7, 8
    else: g, ax, ay = (S_OPEN if jaw > 1 else S0), 4, 8; g = g[:16] + [''.join('k' if c == 'W' else c for c in g[15])] + g[16:] if jaw == 1 else g
    px = {(x - ax, y - ay): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}; px = g(px, view, jaw, lv, st) if (g := hook('head', lv)) else px; return rotated(px, deg) if view == 'side' else px
LETTERS = {1: 'wwuw', 2: 'nnuw', 3: 'nnnn'}
D3 = coat.RAMP['ink']; LETTERS[2] = D3[1] * 2 + 'uw'; LETTERS[3] = D3[2] + D3[1] + D3[2] + D3[1]
CLAW = face.CLAW
def claws(px, dep, st, yaw, lv, cl):
    """three claws a hand: the drawn ones at rest, else strokes along the fingers. cl: (length, letters root to tip, how many) or None"""
    p, kind, side, d, home = st; yaw %= 360; vx, vy, near = screen(p * V(1, 1, 1), yaw)
    front = lambda x, y: dep.get((x, y), -99) < near + 2.5
    if home and cl is None and yaw in (0, 90, 270):
        f, m = 'down' if yaw == 0 else 'right', -1 if yaw == 270 else 1; t = CLAW[kind, f][lv - 1]; w = len(t[0]); x = math.floor(vx * m) - (w // 2 if f == 'down' else 1 if kind == 'hang' else 0); y = min(math.floor(vy - 1), -len(t))
        for j, q in enumerate(t):
            q = q[::-1] if f == 'down' and side > 0 else q
            for k, v in enumerate(q):
                if v != '.' and front((x + k) * m, y + j): px[(x + k) * m, y + j] = v
        return
    a, b, _ = screen(d, yaw); b -= 1; n = math.hypot(a, b); L, tone, many = cl or ((2, 3, 4)[lv - 1], 'W', 3); L = L * max(.45, min(1, n))
    a, b = (a / n, b / n) if n > .15 else (0, 1); vy -= 1; slant = min(abs(a), abs(b)) > .38 * max(abs(a), abs(b))
    if L <= 5:                                       # so short that only straight and diagonal strokes read
        a, b = [int(math.copysign(1, q)) if slant or abs(q) > .7 else 0 for q in (a, b)]; L *= .75 if slant else 1
    steep = abs(b) > abs(a)
    for j in range(many):
        o = (j - (many - 1) / 2) * (3 if slant else 2); x0, y0 = vx + (o if steep else 0) - (0 if steep else abs(o) * .3 * (1 if a > 0 else -1)), vy + (0 if steep else o)
        if slant and L <= 5: c = 3 * (j - many // 2); x0, y0 = vx + a * (c // 2), vy + b * (c // 2 - c)   # three px apart across the stroke: two make a checker
        for i in range(max(1, round(L))):
            q = (math.floor(x0 + a * i + .5), math.floor(y0 + b * i + .5))
            if front(*q) and q[1] <= 0: px[q] = tone[min(len(tone) - 1, int(i / L * len(tone)))]
CACHE = {}; DRY = None; FEED = None                  # build.py: first a dry run that lists every pose, then all drawn side by side, then the real run
def cell(facing, level, P, i=0, props=None, draw=None, cl=None, key=None, bare=False):
    """-> px, Frame: cell_ below, but in a dry run only the Frame (px empty), in the real run the px drawn before"""
    global FEED
    if DRY is not None:
        DRY.append((facing, level, Pose(P), i, props, draw, cl, key, bare)); yaw = round((YAW[facing] + P.spin) % 360 / 5) * 5 % 360; B, F = skeleton(level, i, P, 'right' if 30 <= yaw <= 330 and not 150 < yaw < 210 else 'down'); flatten(B, F)
        if props: props(B, F)
        F.S = lambda p: screen(p, yaw); F.yaw = yaw; F.at = {n: F.S(getattr(F, n))[:2] for n in ('rh', 'lh', 'mouth', 'nape', 'tail', 'rs', 'ls')}; return {}, F
    if FEED is not None:
        sign, px = next(FEED, (None, None))
        if sign == (facing, level, P.key(), i):
            yaw = round((YAW[facing] + P.spin) % 360 / 5) * 5 % 360; B, F = skeleton(level, i, P, 'right' if 30 <= yaw <= 330 and not 150 < yaw < 210 else 'down'); flatten(B, F)
            if props: props(B, F)
            F.S = lambda p: screen(p, yaw); F.yaw = yaw; F.at = {n: F.S(getattr(F, n))[:2] for n in ('rh', 'lh', 'mouth', 'nape', 'tail', 'rs', 'ls')}; return px, F
        print('dry run and real run went apart: the rest drawn one by one (random numbers or clock outside the stage?)'); FEED = None
    return cell_(facing, level, P, i, props, draw, cl, key, bare)
def cell_(facing, level, P, i=0, props=None, draw=None, cl=None, key=None, bare=False):
    """-> px, Frame. props(B, F): adds masses in 3d (B.cap, B.ell, B.tuft with a mat() material) before he is drawn; draw(px, F, S, dep): px laid
    on after, S(p) the place of a 3d point, dep how near what is drawn there lies; cl the claws; key: names props, draw and cl for the cache"""
    yaw = (YAW[facing] + P.spin) % 360; yaw = round(yaw / 5) * 5 % 360; k = (yaw, level, P.key(), i % 8, key) if key is not None or not (props or draw) else None
    if k is not None and k in CACHE: return CACHE[k]
    view = 'front' if yaw < 30 or yaw > 330 else 'back' if 150 < yaw < 210 else 'side'; f = 'down' if view != 'side' else 'right'
    B, F = skeleton(level, i, P, f); h = F.head; fm = form(level); flatten(B, F); model.head(B, h, level, **{}); own = len(B.p)
    if props: props(B, F)
    R, RF = skeleton(level, i, Pose(mane=P.mane if fm.body == 1 and P.mane > 1.3 else 1, wave=P.wave), f); flatten(R, RF); model.head(R, RF.head, level); cells = render(B, yaw); col = coat.colour('d', fm.coat, i, f, RF.head); dye = hook('colour', level); px, dep, grp, lies = {}, {}, {}, {}
    for (x, y), (v, m, g, t, q) in cells.items():
        name = B.p[m][5]; x, y = x - FX, y - FY; dep[x, y] = t; grp[x, y] = g; lies[x, y] = name in ('fore', 'paw', 'claw') or name in TONES
        if name in TONES: ramp, at = TONES[name]; px[x, y] = ramp[sum(v > a for a in at)]
        else:
            w = rest_point(B.p[m], R.p[m], q) if m < own else q; a = (name, v, w, x + FX - 28, y + FY - 32); px[x, y] = dye(level, P.wave, i, f, lambda: col(*a), *a) if dye else col(*a)
    for _ in range(2):
        px = {q: (c if len(nb := [px[u] for a, b in N8 if (u := (q[0] + a, q[1] + b)) in px and grp[u] == grp[q]]) == 0 or nb.count(c) > 1 else max(sorted(set(nb)), key=nb.count)) for q, c in px.items()}
    line = dict(px)
    for (x, y) in px:
        for a, b in N4:
            q = (x + a, y + b)
            if q not in px: line[q] = 'k'
            elif dep[q] - dep[x, y] > (2.2 if grp[q] != grp[x, y] else 3.2): line[x, y] = 'k'
    px = line; S = lambda p: screen(p, yaw)
    for st in B.stamps: claws(px, dep, st, yaw, fm.claw, cl[0 if st[2] < 0 else 1] if cl else None)
    px = {q: c for q, c in px.items() if q[1] <= 0 or bare}
    hx, hy, hz = S(h.c); jaw = 2 if P.jaw > .4 else 1 if P.jaw > .15 or (P.jaw == 0 and i % 8 in (5, 6)) else 0; deg = round(P.pitch / 15) * 15; H = headpx(view, jaw, deg, level, P.wave); L = dict(zip('EDPQK', LETTERS[fm.coat] + 'k'))
    lookleft = (yaw + P.look * 0) % 360 > 180 and view == 'side'; ox, oy = math.floor(hx + .5), math.floor(hy - 1 + .5)
    if view == 'front' and (abs(P.tilt) < 8 or RISES and 0 < P.tilt < 8 + RISES):      # his back behind the crown
        for x in range(ox - 6, ox + 7):
            for y in range(oy - 30, oy - 3 - (max(0, round((P.tilt - 8) / RISES * 14 - ((x - ox) / 3) ** 2)) if P.tilt >= 8 else 0)): px.pop((x, y), None)
    put = set(); hdep = hz + 2.0
    for (x, y), c in H.items():
        q = (ox + (-x if lookleft else x), oy + y)
        if lies.get(q) and dep[q] > hdep + 2: continue
        px[q] = L.get(c, c); put.add(q)
    px = inked(px)
    px = {q: (c if q in put or c in 'kW' or px.get(q) is None or any(px.get((q[0] + a, q[1] + b)) == c for a, b in N8) else max(sorted(set(nb)), key=nb.count) if (nb := [v for a, b in N8 if (v := px.get((q[0] + a, q[1] + b), '.')) not in '.W']) else c) for q, c in px.items()}
    px = inked(px)
    if (g := hook('paint', level)): g(px, F, S, dep, level, i, P, view)
    if draw: draw(px, F, S, dep)
    F.S = S; F.yaw = yaw; F.at = {n: S(getattr(F, n))[:2] for n in ('rh', 'lh', 'mouth', 'nape', 'tail', 'rs', 'ls')}
    if k is not None: CACHE[k] = (px, F)
    return px, F
if __name__ == '__main__':                          # at rest he is the pick
    import time
    from PIL import Image
    sys.path.insert(0, os.path.join(HERE, '..', 'mobs')); import stage; bad = 0; t0 = time.time()
    for f in ('down', 'right'):
        for l in (1, 2, 3):
            p = Image.open(f'{HERE}/../picks/wolf-body-{f}-{l}.png').convert('RGBA').load(); row = []
            for i in range(8):
                want = {(x, y): stage.BACK[p[i * 64 + x, y][:3]] for x in range(64) for y in range(48) if p[i * 64 + x, y][3]}; got = cell(f, l, Pose(), i)[0]
                best = min((len([q for q in {(x + a, y + b) for x, y in got} | set(want) if want.get(q) != got.get((q[0] - a, q[1] - b))]), a, b) for a in (31, 32, 33) for b in (45, 46, 47)); row.append(best)
            bad += sum(r[0] for r in row); print(f, l, row)
    print('px off the pick:', bad, 's a frame:', round((time.time() - t0) / 48, 3))
