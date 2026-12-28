# w_smoke_body.py: the material of The Smoke. few big masses (bones) are drawn out along a wind that curls and lags (drift), then lit as one body
# (tone): crisp and white where the light falls, on the other side no line: it thins to a chequer and torn wisps, grass seen through. Win is a
# window of the picture, so that a small thing costs little. LOOK: the tones of a smoke; thin 0 to 1 dissolves it, from its thin side in.
from blaze import *
RAMP4 = 'nbyW'
LOOK = dict(storm=dict(ramp='nbyW'), dust=dict(ramp='byyW', bias=.12), sky=dict(ramp='byyW', bias=.06), night=dict(ramp='knby', rim='W', bias=.05), sea=dict(ramp='nbyW', gate=.42, bias=.0), thick=dict(ramp='nnby', rim='y'))
class Win:                                           # px x0 to x1, y0 to y1 of the picture, its margins may lie outside
    def __init__(s, x0, y0, x1, y1):
        s.x0, s.y0 = max(-70, math.floor(x0)), max(-60, math.floor(y0)); s.x1, s.y1 = max(s.x0 + 4, min(W + 70, math.ceil(x1))), max(s.y0 + 4, min(H + 50, math.ceil(y1))); s.Y, s.X = np.mgrid[s.y0:s.y1, s.x0:s.x1].astype(float); s.h, s.w = s.X.shape
        s.check = (s.X + s.Y) % 2 < 1; s.bay = BAYER[s.Y.astype(int) % 4, s.X.astype(int) % 4]; s.p = np.zeros((s.h, s.w), int)
    def at(s, A, x, y):                              # A between its px, at places of the picture
        x, y = np.clip(x - s.x0, 0, s.w - 1.001), np.clip(y - s.y0, 0, s.h - 1.001); i, j = x.astype(int), y.astype(int); u, v = x - i, y - j; return (A[j, i] * (1 - u) + A[j, i + 1] * u) * (1 - v) + (A[j + 1, i] * (1 - u) + A[j + 1, i + 1] * u) * v
    def put(s, m, c): s.p[m] = NUM[c]
    def stamp(s, a, lit=None):
        X0, X1, Y0, Y1 = max(0, s.x0), min(W, s.x1), max(0, s.y0), min(H, s.y1)
        if X0 >= X1 or Y0 >= Y1: return
        q = s.p[Y0 - s.y0:Y1 - s.y0, X0 - s.x0:X1 - s.x0]; m = q > 0; a[Y0:Y1, X0:X1][m] = q[m]
        if lit is not None: lit[Y0:Y1, X0:X1][m] = True
def blur(A, n=1):
    for _ in range(n): B = np.pad(A, 1, 'edge'); A = (B[:-2, 1:-1] + B[2:, 1:-1] + B[1:-1, :-2] + B[1:-1, 2:] + 2 * B[1:-1, 1:-1]) / 6
    return A
def spread(m): q = m.copy(); q[1:] |= m[:-1]; q[:-1] |= m[1:]; q[:, 1:] |= m[:, :-1]; q[:, :-1] |= m[:, 1:]; return q
def bones(w, q):                                     # [(x0, y0, r0, x1, y1, r1, z)] -> how deep in it a px lies (px, under 0 outside), how far it stands to the eye
    F = np.full((w.h, w.w), -60.0); Z = np.full((w.h, w.w), -30.0)
    for x0, y0, r0, x1, y1, r1, z in q:
        ex, ey = x1 - x0, y1 - y0; u = np.clip(((w.X - x0) * ex + (w.Y - y0) * ey) / (ex * ex + ey * ey + 1e-6), 0, 1); d = np.hypot(w.X - x0 - u * ex, w.Y - y0 - u * ey); r = r0 + (r1 - r0) * u; F = np.maximum(F, r - d); Z = np.maximum(Z, np.where(d < r, z + np.sqrt(np.clip(r * r - d * d, 0, None)), -30))
    return F, Z
def swirl(w, s, t, seed):                            # a wind that only curls, two sizes, drifting up
    e = .5; P = lambda u, v: noise(u / s + 90, v / s + t * .06 + 90, seed) + .45 * noise(u / s * 2.1 + 50, v / s * 2.1 + t * .13 + 50, seed + 1); return (P(w.X, w.Y + e) - P(w.X, w.Y - e)) / (2 * e) * s, -(P(w.X + e, w.Y) - P(w.X - e, w.Y)) / (2 * e) * s
def drift(w, F, Z, flow, t, seed, s, curl=1.0, n=11, loss=1.0, tear=.6):     # drawn out along flow (px): each px looks back along the wind for what was there. s: the size of a curl
    L = math.hypot(*flow) or 1; ux, uy = flow[0] / L, flow[1] / L; wx, wy = swirl(w, s * 1.25, t, seed); al, ac = w.X * ux + w.Y * uy, w.Y * ux - w.X * uy; st = noise((al - t * max(.5, L * .045)) / (s * 2.6) + 70, (ac + wx * s * .5) / (s * .62) + 70, seed + 3); best, bz, age = np.full(F.shape, -60.0), np.full(F.shape, -30.0), np.zeros(F.shape)
    for i in range(n):
        k = i / (n - 1); b = (k ** 1.3 * 1.5 + .08) * curl * s * .6; X, Y = w.X - flow[0] * k + wx * b, w.Y - flow[1] * k + wy * b; f = w.at(F, X, Y) - s * k * loss * (.15 + 2.2 * tear * st ** 1.3); m = f > best; best[m] = f[m]; bz[m] = w.at(Z, X, Y)[m]; age[m] = k
    return blur(best, 2 if s > 9 else 1), bz, blur(age, 1)
def light(Z): gy, gx = np.gradient(blur(Z, 2)); return (gx * .5 + gy * .8 + .45) / np.sqrt(gx * gx + gy * gy + .6)
def tone(w, F, Z, age, S, t, seed, look='storm', sh=0, op=.45, big_=1.0, thin=0, bump=1.0, bias=0, ramp=None, rim=None, holes=0):       # lit from the upper left. op: how far down the wind it is still whole; holes: grass seen in its shade
    q_ = dict(LOOK[look]) if isinstance(look, str) else look; ramp, rim, bias, holes, op = ramp or q_['ramp'], rim or q_.get('rim'), bias + q_.get('bias', 0), max(holes, q_.get('holes', 0)), min(op, q_.get('op', op)); op = op * (1 - thin) if thin else op
    wx, wy = swirl(w, 7 * S, t, seed + 5); u, v = w.X + wx * 2.2 * S + t * .25, w.Y + wy * 2.2 * S + t * .4; bl = lambda s_, k: np.abs(2 * noise(u / s_ + 9, v / (s_ * .85) + 9, seed + k) - 1)
    if thin: F = F - thin * 9 * S * noise(u / (4.5 * S) + 30, v / (3 * S) + 30, seed + 9) - max(0, thin - .6) * 8 * S; age = age + thin * .5
    h = blur(np.maximum(Z, -5 * S), round(1 + S)) + bump * (bl(10 * S * big_, 0) * 7 * S + bl(5 * S * big_, 1) * 1.8 * S * np.clip(.3 + age * 2, 0, 1)); l = blur(light(h), 2 if S > 2 else 1) - sh + bias
    m = F > 0; q = np.ones(F.shape, int); q[l > .50] = 2; q[l < .02] = 0; q[l > .86] = 3; d = max(1.3, 1.2 * S); edge = (w.at(F, w.X - d * .6, w.Y - d) <= 0) & (l > .25); edge &= noise(u / (9 * S) + 70, v / (9 * S) + 70, seed + 11) > q_.get('gate', -1); dim = np.ndim(sh) == 0 and sh > 0; q[edge] = 2 if dim else 3; q[(age > op) & (q == 1)] = 2
    c = np.array([NUM[c] for c in ramp])[q]; c[edge & (not dim)] = NUM[rim or ramp[3]]; w.p[m] = c[m]; w.p[m & (age > op) & (F < S * (.8 + 3 * (age - op))) & ~w.check] = 0
    if holes: w.p[m & (l < holes) & ~w.check & (F > S)] = 0; w.p[m & (l < holes - .4) & (w.bay < .5)] = 0
    w.p[(F <= 0) & (F > -.8 * S) & (age > .3) & w.check & (w.bay < .3) & (w.p == 0)] = NUM[ramp[2]]; return m
def lock(x, y, r, ang, l, hook, t, sd, z=0):         # a strand of it that sways and rolls over at its end, as bones
    B = []; n = 9; A = math.radians(ang); X, Y = x, y; st = l / n; sw = .35 * math.sin(t * .16 + sd * 2.1)
    for i in range(n):
        k = (i + 1) / n; A += .175 * math.sin(k * 5 + sd * 1.7 - t * .2) + sw * .12 + math.radians(hook) * max(0, k - .45) ** 1.5 * .9; X1, Y1 = X + math.cos(A) * st * (1 - .35 * k), Y + math.sin(A) * st * (1 - .35 * k); B.append((X, Y, r * (1 - (i / n) ** 1.7 * .86), X1, Y1, r * (1 - k ** 1.7 * .86), z)); X, Y = X1, Y1
    return B
