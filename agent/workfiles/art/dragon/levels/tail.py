"""tail.py: the Late Tail. level 2 has a real tail that swings after him, level 3 far too much of it: it runs behind him in waves, comes in when he
has long stopped, winds under him behind his planted hands and stands up over his back, hook last. The tail is a line of places on the ground (screen x, screen y, height) that lives in me.mind and
slides along itself; props() hands it to the puppet as a tube, so he and his tail hide each other as they should. DRAKE_LOOK=tail python3 build.py show_levels"""
from scene import *
import numpy as np
import skulls
from drake import unit, YAW, cr
FORM = {2: Form(1.5, head=2), 3: Form(2.25, head=3)}
mat('serpent', 'kwrr', .40, True); mat('band', 'kwww', .8); mat('hook', 'kuss', .62, True); mat('spine', 'kuss', .7)
LONG = {2: 43, 3: 119}; STEP = 2.2; SQ = 1.35                                   # px of tail; px between two places; a px down the screen is this long
THICK = {2: ((0, 3.3), (10, 2.8), (26, 2.1), (38, 1.4), (43, 1)), 3: ((0, 4.2), (14, 3.8), (46, 3.2), (82, 2.4), (108, 1.8), (119, 1.4))}
def places(lv): return np.linspace(0, LONG[lv], round(LONG[lv] / STEP) + 1)
def thick(lv, s): return np.interp(s, *zip(*THICK[lv]))
def along(p): return np.concatenate([[0], np.cumsum(np.sqrt((np.diff(p, axis=0) ** 2 @ np.array([1, SQ * SQ, 1])) + 1e-9))])
def spaced(p, s):                                   # the line p measured out anew; too short a line is shared out evenly
    a = along(p); s = s * min(1, a[-1] / s[-1]); return np.column_stack([np.interp(s, a, p[:, j]) for j in range(3)])
def swell(s, t, lv): return np.exp(-(((s - (t % 72) * (LONG[lv] + 60) / 72 + 30) / 11) ** 2))                      # the muscle that moves it on, root to tip
def creep(t):                                       # slides on, stops, slides on, stops, comes back: 0 to 1 in 144 frames
    t %= 144; return ease((t - 10) / 22) * .55 + ease((t - 52) / 16) * .45 - ease((t - 92) / 44)
def drops(lv, s, root, r): return np.maximum(r, root * np.clip(1 - s / (root * 1.25 + 4), 0, 1) ** 1.4)              # how high it is where it comes down from the rump
LINE = {                                            # level 3 lying, four drawings: off his rump, one bight under him, behind his hands, back across its own root and up; (screen x, screen y, height)
    'right': ((-24, 0, 8.5), (-30, 2, 5), (-34, 4, 1), (-32, 6.5, 0), (-23, 6.5, 0), (-14, 4.6, 0), (-7, 1.5, 0), (-9, -3, 0), (-18, -5, 0), (-28, -5, 3), (-35, -4, 10), (-38, -4, 19), (-37, -4, 29), (-32, -4, 37)),
    'down': ((8, -5, 5), (17, -7, 2), (25, -4, 1), (26, 0, 0), (20, 2, 0), (12, 0.3, 0), (3, 4.5, 0), (-6, 3.5, 0), (-14, 0.8, 0), (-24, -2, 4), (-31, -4, 13), (-34, -4, 24), (-31, -4, 37)),
    'up': ((1, 6, 6), (6, 8.5, 1), (16, 8.5, 0), (25, 6.5, 0), (27, 2, 0), (19, -2, 0), (8, -3, 0), (-8, -2, 0), (-20, 1, 0), (-28, 3, 5), (-33, 3, 14), (-35, 3, 25), (-31, 3, 36))}
FLAT = {'right': ((-33, -4, 0), (-44, -1, 0), (-54, 3, 0), (-65, 2, 0), (-75, -2, 0)), 'down': ((-24, -3, 0), (-35, -3, 0), (-46, 1, 0), (-57, 2, 0), (-67, -1, 0)), 'up': ((-34, 9, 0), (-44, 5, 0), (-54, 6, 0), (-63, 10, 0), (-73, 9, 0))}     # its end while the hook still lies
@functools.lru_cache(maxsize=None)
def lines():                                        # by where his back points, 0 90 180 270 degrees: left up right down; [0] hook on the ground, [1] hook up
    o = []
    for d in ('left', 'up', 'right', 'down'):
        up = np.array(LINE['right' if d == 'left' else d], float); m = (-1, 1, 1) if d == 'left' else (1, 1, 1); flat = np.vstack([up[:8], FLAT['right' if d == 'left' else d]]); o.append([cr(np.vstack([(up[0] + (0, 0, 3)) * (.6, .4, 1), q]) * m, 70) for q in (flat, up)])
    return np.array(o)
def lying(lv, phi, wind, root, t, k=1., tight=0.):  # the line it wants to lie in; phi(share of the length): degrees his back points to there; k: how far the loop is open
    r0 = np.array(root, float)
    q = np.linspace(0, 1, 26); side = np.array([phi(v) for v in q]); w = math.sin(t / 144 * math.tau * 2); f = np.sin(np.radians(side)); front = np.clip(-f, 0, 1); back = np.clip(f, 0, 1); flat = 1 - front - back
    bow = flat * (np.sin(q * 5.6) * 22 * wind - wind * 9 * q * w) + front * wind * (64 + 42 * q ** .8 + 6 * np.sin(q * 6) + 5 * w * q) + back * np.sin(q * 5.4) * 44 * wind * (1 + .15 * w)
    far = flat * (15 + 24 * q) + front * (13 + 21 * q) + back * (6 + 32 * q); th = np.radians(side + bow); y = np.sin(th) * far * (.34 * flat + .34 * front + .42 * back) + flat * np.sin(q * 5.6) * 2.4
    return np.vstack([r0, np.column_stack([np.cos(th) * far, y, np.zeros(26)])])
class Tail:
    """p: the core line, world px; what is drawn is p with the waves on it. open: how far the loop round him has opened; mode: what he does with it"""
    def __init__(s, me):
        s.now = me.c.t; s.lv = me.level; s.up = 1.; s.going = 0; s.haul = 1; s.loose = 0; s.s = places(s.lv); s.n = len(s.s); s.phi = [s.back(me)] * 90; s.wind = s.way(me); s.home = np.array([me.x, me.y], float); s.open = 1.; s.wave = 0.; s.gone = 0.; s.pull = s.dpull = 0.; s.mode = None; s.t0 = 0; s.slow = 12; s.quiet = 99; s.since = 99; s.root = V3(rump(s.lv, me.dir), 0); s.p = s.want(me, 1, now=True); s.shown = s.p.copy(); s.trail = []; s.lift = np.zeros(s.n); s.speed = 0; s.bent = 0; s.nv = np.tile((0., 0., 1.), (s.n, 1)); s.cv = np.array([0., 0., 1.])
        for j in range(-48, 0): s.step(me, j)
    def back(s, me): y = math.radians(YAW[me.dir] + me.p.spin); return math.degrees(math.atan2(-math.cos(y), -math.sin(y)))
    def way(s, me): return {'right': -1, 'left': 1, 'down': 1, 'up': 1}[me.dir]
    def want(s, me, k, now=False):
        lag = 13 if s.lv == 3 else 11; h = s.phi
        def phi(v): i = 0 if now else v ** 1.3 * lag; a = int(i); return h[-1 - a] + (h[-2 - a] - h[-1 - a]) * (i - a)
        t = s.now
        if s.lv == 3:
            u = np.linspace(0, 1, 70); a = np.array([phi(v) for v in u]) / 90 % 4; i = a.astype(int) % 4; f = (a - np.floor(a))[:, None]; f = f * f * (3 - 2 * f); n = np.arange(70); L = lines(); flat, up = (L[i, j, n] * (1 - f) + L[(i + 1) % 4, j, n] * f for j in (0, 1)); q = flat + (up - flat) * s.up
            w = np.clip((u - .62) / .38, 0, 1)[:, None] ** 1.6 * s.up; c = -np.sign(q[-1, 0]) if abs(q[-1, 0]) > 3 else 1; q += w * ((c * (math.sin(t / 144 * math.tau * 2) * 2.2 + s.pull * 60), 0, 1.6 * math.sin(t / 144 * math.tau * 2 + 1.9) - s.pull * 75))
            q[0] = s.root; q[:, :2] = q[0, :2] + (q[:, :2] - q[0, :2]) * k; q[:, :2] += s.home * (k >= 1) + np.array([me.x, me.y]) * (k < 1); q[0] = s.root + (me.x, me.y, 0)
            if k < 1: return q
            q = spaced(q, s.s + (3 - 6 * creep(t)) * np.clip(s.s / 50, 0, 1)); q[1:, 2] = np.maximum(q[1:, 2], thick(3, s.s)[1:] * (1 - np.interp(s.s, u * LONG[3], np.where(i == 2, f[:, 0], np.where(i == 3, 1 - f[:, 0], 0)))[1:])); return q      # facing us it lies a little deeper, so that his claws stand on it
        q = lying(s.lv, phi, s.wind, s.root, t, k, s.pull); q[1:, :2] += s.home - (me.x, me.y); q[:, :2] += (me.x, me.y); return spaced(q, s.s) if k >= 1 else q
    def step(s, me, ahead=0):
        c = me.c; s.now = c.t + ahead; v = math.hypot(me.vx, me.vy); f = s.back(me); s.phi.append(s.phi[-1] + (f - s.phi[-1] + 180) % 360 - 180); s.phi = s.phi[-90:]; s.gone += v; x, y = me.x, me.y
        if s.phi[-1] > 720 or s.phi[-1] < -720: n = round(s.phi[-1] / 360) * 360; s.phi = [q - n for q in s.phi]
        s.dpull = s.dpull * .7 - s.pull * .22; s.pull += s.dpull; far = math.dist(s.home, (x, y)); s.wave += ((1 if v > 2 else .55 if v > .8 else 0) - s.wave) * (.16 if v > .8 else .1)
        old = s.p.copy(); root = np.array([x + s.root[0], y + s.root[1], s.root[2] + me.lift]); s.quiet = s.quiet + 1 if v < .9 else 0
        s.going = s.going + 1 if v > .7 else 0
        if (far > 13 or s.lv == 3 and far > 5 and s.going > 6) and s.mode is None: s.mode = 'run'; s.open = 0; s.haul = 1
        if s.mode == 'run' and s.quiet > 1: s.mode = None; s.home = np.array([x, y]); s.open = 0; s.wind = s.way(me); s.since = 0; s.lap = 0
        if s.mode is None: s.home = s.home + (np.array([x, y], float) - s.home) * .12
        w = abs(me.p.tail[0]) > 46
        if w and s.mode != 'whirl': s.mode = 'whirl'; s.t0 = c.t
        s.loose += ((.8 if s.lv == 3 and not .3 < v < 2 and (s.mode == 'run' or s.mode is None and s.open < .6 or s.mode == 'whirl' and c.t - s.t0 > 10) else 0) - s.loose) * .2; wave = max(s.wave, s.loose)      # never a straight rod
        core = s.s * (1 - .36 * wave if s.lv == 3 else 1 - .14 * s.wave); age = c.t - s.t0; goal = None
        if s.mode == 'whirl':
            d = min(1, age / 9); r = s.s * (.56 if s.lv == 3 else .95); a = np.radians([s.phi[-1 - int(q)] + (s.phi[-2 - int(q)] - s.phi[-1 - int(q)]) * (q % 1) for q in s.s / LONG[s.lv] * 3.2]); goal = np.column_stack([x + np.cos(a) * (r + 7), y + np.sin(a) * (r + 7) * .34, 3 + 3 * np.sin(s.s / LONG[s.lv] * 3)]); s.p += (goal - s.p) * (.12 + .75 * d * d); s.p[0] = root
            if age > 12 and abs(s.phi[-1] - s.phi[-2]) < 3: s.mode = 'run'
        elif s.mode == 'crack' and s.lv == 2:
            u = np.clip((age * LONG[s.lv] / 5 - s.s) / 24, 0, 1); a = math.radians(s.phi[-1]); r = s.s * .9; goal = np.column_stack([x + math.cos(a) * (r + 8), y + math.sin(a) * (r * .5 + 4) + np.sin(s.s / 9) * 1.2 * (1 - s.s / LONG[s.lv]), 12 * np.sin(u * math.pi)]); s.p += (goal - s.p) * (.85 * u)[:, None]; s.p[0] = root
            if age == 7: tx, ty = goal[-1][:2]; w_ = math.degrees(a); c.burst('dirt', tx, ty, 1, 5, 2.6, w_, 46, lift=1.7, shape='chip', rest=26, glow=False); c.burst('turf', tx, ty, 1, 4, 2.8, w_, 60, lift=1.4, shape='leaf', rest=24, glow=False); [c.puff(tx + math.cos(a) * (2 + 3 * q), ty + q % 2, 2, 4 - q * .6, 'Wssu', 13 + q, vx=math.cos(a) * 1.4, vu=.2, wait=q // 2) for q in range(3)]
            if age > 12: s.mode = 'run'; s.quiet = 0
        elif s.mode == 'crack':                      # a wave runs down it and throws the tip
            q = s.s / LONG[s.lv]; at = age / 11 * 1.15; u = np.clip((at - q) / .16, 0, 1); a = math.radians(s.phi[-1]); r = s.s * .56; w = np.exp(-((q - at) / .13) ** 2) * np.clip(q * 5, 0, 1); side = np.sin(q * 11 - age * .5) * 6.5 * np.clip(q * 3, 0, 1) * (1 - .4 * q)
            goal = np.column_stack([x + math.cos(a) * (r + 8) - math.sin(a) * side, y + math.sin(a) * (r * .5 + 4) + math.cos(a) * side * .7, thick(s.lv, s.s) + 21 * w]); s.p += (goal - s.p) * np.maximum(.8 * u, .75 * w)[:, None]; s.p[0] = root
            if age == 11: tx, ty = goal[-1][:2]; w_ = math.degrees(math.atan2(math.sin(a), math.cos(a))); [c.pieces.append(Piece(SOD[q % 3], tx + math.cos(a) * 3 * q, ty + q % 3 - 1, 3, vx=math.cos(a) * (.9 + .4 * q), vy=math.sin(a) * .8 + (q % 3 - 1) * .3, vu=3.2 - .4 * q, g=.3, spin=.2, rest=8)) for q in range(4)]; [c.puff(tx + math.cos(a) * (2 + 3 * q), ty + q % 2, 2, 5.5 - q * .6, 'Wssu', 13 + q, vx=math.cos(a) * 1.4, vu=.2, wait=q // 2) for q in range(5)]
            if age > 14: s.mode = 'run'; s.quiet = 0
        elif s.mode == 'arch': s.arch(me, root, age)
        elif s.mode == 'fall': s.fall(me, root, age)
        elif s.mode == 'run':
            s.p[0] = root; s.p = spaced(np.vstack([root, s.p]), core)
        elif s.open < 1 and s.lv == 3:               # it is still coming in: the loop opens round him and draws the rest after it
            s.open = min(1, s.open + max(.014, .062 * (1 - s.open) ** .7) * s.haul); q = s.want(me, s.open); m = 1 + 61; lap = q[:m]; got = along(lap)[-1]; rest = s.p[core > max(s.lap, got * .0) + 1]; s.lap = got; s.p = spaced(np.vstack([lap, rest]) if len(rest) else lap, core)
        else:
            s.open = 1; g = s.want(me, 1); s.since += 1; late = s.s / LONG[s.lv] * s.slow; s.p += (g - s.p) * (np.interp(s.s, (0, LONG[s.lv]), (.6, .24)) * np.clip((s.since - late) / 9, 0, 1) ** 1.5)[:, None]; s.p = spaced(s.p, s.s) if s.since < 60 else s.p; s.p[0] = root
        s.up += (1.12 - s.up) * .11 if s.mode is None and s.open >= 1 and s.since > 6 else (0 - s.up) * .3; s.up = min(1, s.up)
        r = thick(s.lv, s.s)
        if s.mode not in ('whirl', 'crack', 'arch', 'fall') and not (s.lv == 3 and s.mode is None and s.open >= 1): h = drops(s.lv, s.s, root[2], r); s.p[:, 2] += (h - s.p[:, 2]) * (.45 if s.quiet < 60 else 1); s.p[0, 2] = root[2]
        out = s.p.copy()
        if wave > .02: d = np.gradient(s.p[:, :2], axis=0); d = d / (np.hypot(*d.T)[:, None] + 1e-6); amp = wave * (5.2 if s.lv == 3 else 3) * np.clip((s.s - 8) / 22, 0, 1); o = np.sin((core - s.gone) * math.tau / (27 if s.lv == 3 else 24)) * amp; out[:, 0] -= d[:, 1] * o; out[:, 1] += d[:, 0] * o * .72
        if s.mode is None and s.open >= 1 and s.lv == 3: out[:, 2] += 1.5 * swell(s.s, s.now, 3) * np.clip(s.s / 20, 0, 1)
        w = 28 if s.lv == 3 and s.mode == 'run' else 17 if s.lv == 3 else 13; q = np.clip((s.s - LONG[s.lv]) / w + 1, 0, 1); up = (7 * (1 - s.up) if s.lv == 3 else 5) * (1 - .4 * s.wave) if s.mode is None else 1; tick = ease((s.now % 72 - 40) / 14) - heavy((s.now % 72 - 60) / 5); s.lift = s.lift + ((q ** 1.6) * (up * (1 if s.mode is None else 13 if s.lv == 3 and s.mode == 'run' else 6) + 3 * tick * (s.mode is None and s.lv == 2)) - s.lift) * .4; out[:, 2] += s.lift
        s.bent = s.wave if s.mode in (None, 'run') else -1 if s.mode in ('arch', 'fall') else .6
        if s.lv == 3:                                # the thorns keep the upper side, up the risen end the outer one; they roll there, never jump
            d = np.gradient(out, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-6; to = np.column_stack([x - out[:, 0], (y - out[:, 1]) * .1, np.zeros(s.n)]); to /= np.linalg.norm(to, axis=1)[:, None] + 1e-6; w = np.clip((out[:, 2] - 10) / 10, 0, 1)[:, None]; g = (0, 0, 1) * (1 - w) + (np.array([0, 0, .5]) - to) * w; g -= (g * d).sum(1)[:, None] * d; s.nv += (g / (np.linalg.norm(g, axis=1)[:, None] + .2) - s.nv) * .25
            g = to[-1] * w[-1] + (0, 0, 1 - 1.5 * w[-1, 0]); g = g - (g @ d[-1]) * d[-1]; s.cv += (g / (np.linalg.norm(g) + .1) - s.cv) * .3
        was = s.shown[-1]; s.shown = out; s.speed = math.dist(was[:2], out[-1][:2])
        if s.mode == 'run' and s.speed > 1.6 and c.t % 3 == 0: c.burst('turf', out[-1][0], out[-1][1], 1, 2, 1.2, None, 360, lift=1.5, shape='leaf', rest=14, life=14, glow=False)
        if s.speed > .8 and s.mode in (None, 'run', 'arch'): s.trail.append((out[-1][0], out[-1][1], c.t)) if s.lift[-1] >= 0 and out[-1][2] < 14 else None
        s.trail = [q for q in s.trail if c.t - q[2] < 48]
    ARCH = ((0, ((-31, 6, 2), (-26, 3, 8), (-8, 3, 2), (-19, 3, -5), (-37, 10, -4), (-39, 26, -4), (-28, 40, -4))), (15, ((-20, 12, 0), (-36, 20, -2), (-43, 42, -3), (-30, 62, -3), (-8, 64, -3), (6, 74, -3), (24, 69, -3))),
            (36, ((-20, 12, 0), (-38, 22, -2), (-46, 46, -3), (-37, 66, -3), (-19, 72, -3), (-6, 80, -3), (10, 79, -3))), (41, ((-19, 14, 0), (-32, 34, -3), (-22, 56, -3), (4, 62, -3), (30, 50, -2), (47, 25, 0), (56, 5, 2))), (53, ((-19, 12, 0), (-31, 28, -3), (-20, 48, -3), (4, 55, -3), (29, 45, -2), (47, 23, 0), (56, 3, 2))))
    def arch(s, me, root, age):                      # it stands up behind him, over his wings, and comes down before him: (ahead, up, down the screen) at frames
        c, f = me.c, me.f; T = [k for k, _ in s.ARCH]; i = max(j for j, k in enumerate(T) if k <= age); j = min(i + 1, len(T) - 1); u = (age - T[i]) / max(1, T[j] - T[i]); u = u ** 2.6 if T[i] == 36 else ease(u); a, b = (np.array(s.ARCH[q][1], float) for q in (i, j)); w = np.linspace(0, 1, 7)[:, None]
        if T[i] in (0, 36): m = np.clip(u * 1.5 - (w if T[i] == 0 else 0) * .5, 0, 1); q = a + (b - a) * m
        else: q = a + (b - a) * u + (np.sin(age * .33 - w * 3) * w * 3.4 * np.array([1, .4, 0]) if T[i] == 15 else 0)
        q = cr(np.vstack([[0, 0, 0], q]), 60); q = q[4:]; goal = np.column_stack([me.x + q[:, 0] * f, me.y + q[:, 2], np.maximum(q[:, 1], 2)]); goal[0] = root; a_ = along(goal); goal = np.column_stack([np.interp(s.s * a_[-1] / s.s[-1], a_, goal[:, j]) for j in range(3)]); s.p += (goal - s.p) * min(1, .35 + age * .06)
        x, y = s.p[-1][:2] + (6 * f, 1)
        if age == 41:
            c.stop = 3; c.jolt = 6; c.thud(x, y, 1.6); c.gouge(x + 2 * f, y + 1, 4, 22); c.gouge(x + 10 * f, y + 3, 24, 10); c.gouge(x + 10 * f, y - 2, -20, 10); [c.pieces.append(Piece(SOD[j % 3], x + f * 3 * j, y + j % 3 - 1, 3, vx=f * (1.1 + .5 * j), vy=(j % 3 - 1) * .35, vu=4.6 - .5 * j, g=.34, spin=.22, rest=40)) for j in range(6)]
            for j in range(9): c.puff(x + f * (2 + j * 3.2), y + ((j * 5) % 7 - 3) * .5, 2 + j % 3, 7 - j * .5, 'Wssu', 20 + j, vx=f * (1.6 - j * .08), vu=.25, wait=j // 2)
        if age >= 53: s.mode = 'fall'; s.t0 = me.c.t; s.was = s.p.copy()
    DOWNLINE = ((-26, 3), (-34, 7), (-24, 11), (-6, 11), (12, 13), (30, 11), (46, 13), (62, 9))
    def fall(s, me, root, age):                      # off him to our side, root first, hook last: (ahead, down the screen)
        q = cr(np.column_stack([np.array(s.DOWNLINE, float), np.zeros(8)]), 60); q = np.column_stack([me.x + q[:, 0] * me.f, me.y + q[:, 1], q[:, 2]]); a = along(q); q = np.column_stack([np.interp(s.s * a[-1] / s.s[-1], a, q[:, j]) for j in range(3)]); u = np.clip((age + 1 - s.s / LONG[3] * 4) / 5, 0, 1); s.p[:, :2] = s.was[:, :2] + (q[:, :2] - s.was[:, :2]) * (u ** 1.5)[:, None]; r = thick(3, s.s); s.p[:, 2] = r + (s.was[:, 2] - r) * (1 - u ** 2.2); s.p[0] = root
        if age in (4, 6, 8): j = {4: 16, 6: 32, 8: 52}[age]; me.c.dust(s.p[j][0], s.p[j][1] + 1, 6 + age // 2, me.f)
        if age >= 10: s.mode = None; s.home = np.array([me.x, me.y], float); s.open = 0; s.lap = 0; s.since = 0; s.haul = 1.5; s.wind = s.way(me)
SOD = [Cell({(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}).px for rows in (('.gggg.', 'kuuuuk', '.kwuk.'), ('ggg.', 'kuuk', '.kk.'), ('.ggg', 'kuuk', 'kwk.'))]     # clods with the grass still on
def V3(a, lift): return np.array([a[0], a[1], a[2] - lift], float)
@functools.lru_cache(maxsize=None)
def rump(lv, dir): f = drake.dims(FORM[lv].body, FORM[lv].size); a, z = f['trunk'][0][1] + 1, f['trunk'][0][2]; return {'down': (0, a * .25, z), 'up': (0, -a * .25, z), 'right': (a, 0, z), 'left': (-a, 0, z)}[dir]
def build(B, lv, q, r, t, wave=0, nv=None, cv=None):                           # q: places seen from him (screen x, screen y, height)
    m = q[10:60, :2].mean(0) if lv == 3 else q[0, :2]; v = np.gradient(q[:, :2], axis=0); w = q[:, :2] - m; out = 1 if (w[:, 0] * v[:, 1] - w[:, 1] * v[:, 0]).sum() > 0 else -1      # which side of it looks away from him
    n = len(q); m = 34 if lv == 3 else n; B.tube('serpent', np.column_stack([q, r])[:m + 1], 'serpent', 'serpent', 2); lv == 3 and B.tube('serpend', np.column_stack([q, r])[m:], 'serpent', 'serpend', 2); e = unit(q[-1] - q[-4]); s = places(lv); big = 1 if lv == 3 else .7
    o = unit(np.array([v[-2, 1], -v[-2, 0]])) * out; x = unit(np.array([e[0] + o[0] * .9 * (1 - wave), (e[1] + o[1] * .9 * (1 - wave)) * .3, 0]) + 1e-6); T = q[-1]; g = big * (1 - .55 * wave); h = [T - e * 2, T + x * 3 * big + (0, 0, 1.2 * g), T + x * (6 + wave) * big + (0, 0, 4.2 * g), T + x * (6.4 + 3 * wave) * big + (0, 0, 8 * g), T + x * (4 + 6 * wave) * big + (0, 0, 11.5 * g)]
    if lv == 3: h = [T - e * 2, T + e * 3 + cv * .3, T + e * 6.5 + cv * 2.4, T + e * 8.6 + cv * 6.4, T + e * 8.2 + cv * 11.5]
    B.tube('hook', [(*p, w * (1.15 if lv == 3 else .85)) for p, w in zip(h, (1.7, 2.1, 1.9, 1.3, .3))], 'hook', 'hook', 3)
    d = np.gradient(q, axis=0)
    for j in range(3, n - 5):
        lean = -unit(d[j]) * .75 + (0, 0, 1); top = q[j] + (0, 0, r[j] * .6)
        if s[j] < (22 if lv == 2 else 12): j % 2 or B.thorn(f'mane_t{j}', top, lean, r[j] * .5 + (3.4, 2.6)[lv == 2] * (1 - .5 * s[j] / LONG[lv]), 1.3, 'mane', 'mane')
        elif lv == 3 and j % 10 in (0, 5) and 14 < j < n - 6: B.thorn(f'spine{j}', q[j] + nv[j] * r[j] * .5, nv[j] - unit(d[j]) * (.55, .12, .55), r[j] * .6 + (5.4, 3.6)[j % 10 // 5] * (1.1 - .4 * s[j] / LONG[3]), 1.4, 'spine', f'spine{j}')
        if s[j] > 8 and (j % 4 == 2 if lv == 2 else j % 5 == 3): B.tube(f'band{j}', [(*(q[j] + d[j] * a), r[j] + .12) for a in (-.3, .3)], 'band', 'serpent' if j < m else 'serpend', 1)
def local(F, w):                                     # screen place -> his own axes: a px down the screen is four px nearer in the puppet
    c, s = math.cos(math.radians(F.yaw_)), math.sin(math.radians(F.yaw_)); x, y, z = w[:, 0], w[:, 1] * 4, w[:, 2]; return np.column_stack([x * c - y * s, x * s + y * c, z])
def lay(B, F, lv, q, t, wave=0, nv=None, cv=None):
    b2 = drake.Body(); build(b2, lv, q, thick(lv, places(lv)) * (1 + (.16 * swell(places(lv), t, lv) if lv == 3 else 0)), t, wave, nv, cv)
    for p in b2.p: m = p.pts.copy(); m[:, :3] = local(F, p.pts[:, :3]); p.pts = m
    B.p += b2.p
def mass(B, F, lv, i, P):
    B.drop('tail'); B.drop('mane'); N = F.neckline; k = F.k; line = [(p[:3], r) for p, r in zip(N[1:7], N[1:7, 3])][::-1]; back = [F.T((0, a, z)) for _, a, z, _ in F.f['trunk'][::-1]]; pts = [p + (0, 0, r * .55) for p, r in line] + [p + (0, 0, w[3] * .6) for p, w in zip(back[1:], F.f['trunk'][::-1][1:])]; pts = cr(np.array(pts), 13)
    for j in range(13): w = unit(pts[min(12, j + 1)] - pts[max(0, j - 1)]); B.thorn(f'mane_{j}', pts[j], w * .9 + (0, 0, 1), (3.6 + lv * .7 + 1.2 * (j % 2)) * k, 1.5, 'mane', 'mane')
    if not LIVE:                                     # a still picture of him (measure.py): the tail as it lies
        from types import SimpleNamespace as N_
        dir = 'right' if F.q else 'down'; me = N_(level=lv, dir=dir, p=P, x=0., y=0., vx=0, vy=0, lift=0, breath=0, mind={}, c=N_(t=0)); T = Tail(me); F.yaw_ = YAW[dir]; T.step(me); [T.step(me) for _ in range(20)]; lay(B, F, lv, T.shown, 0, 0, T.nv, T.cv)
LIVE = []
def put(me):                                         # the tail as the puppet's part, from where it lies in the world
    def props(B, F):
        T = me.mind['tail']; F.yaw_ = drake.yawed(me.dir, me.p); q = T.shown - (me.x, me.y, me.lift); m = T.shown[:, :2]; lay(B, F, me.level, q, me.c.t, T.bent, T.nv, T.cv); near = [(np.hypot(m[14:, 0] - f.x, (m[14:, 1] - f.y) * 1.5).min(), f) for f in me.c.foes if not f.hidden]; at = local(F, q); F.tail = at[-1]
        if near: f = min(near, key=lambda v: v[0])[1]; F.tail = at[14 + int(np.hypot(m[14:, 0] - f.x, (m[14:, 1] - f.y) * 1.5).argmin())]
    return props
def live(me):
    T = me.mind.get('tail'); LIVE or LIVE.append(1)
    if T is None: T = me.mind['tail'] = Tail(me); me.props = put(me)
    s = drake.skeleton(me.level, me.breath, me.p, drake.yawed(me.dir, me.p))[1]; a = s.T((0, s.f['trunk'][0][1] + 1, s.f['trunk'][0][2])); y = math.radians(drake.yawed(me.dir, me.p)); T.root = np.array([a[0] * math.cos(y) + a[1] * math.sin(y), (a[1] * math.cos(y) - a[0] * math.sin(y)) * .25, a[2]]); T.step(me)
def blow(me, foe, way, size):
    T = me.mind.get('tail')
    if T is None or T.mode in ('whirl', 'arch'): return
    if size >= 1.2: T.mode = 'crack'; T.t0 = me.c.t
    else: T.dpull = .1
def over(me, sc):                                    # running away from us it trails out of the puppet's canvas: the rest of it is drawn by itself
    T = me.mind.get('tail')
    if T is None or T.shown[:, 1].max() - me.y < 56: return
    j = max(0, int(np.argmax(T.shown[:, 1] - me.y > 52)) - 2); B, F = drake.Body(), drake.Frame(); F.yaw_ = 0; lay(B, F, me.level, T.shown - (me.x, me.y, me.lift - 56), me.c.t, T.bent, T.nv, T.cv); col, M, G, L, D, A, weld = drake.render(B, 0); drake._ink(col, M, G, D, weld); drake.C.finish(col.ctypes.data, None); ys, xs = np.nonzero(col)
    sc.put(Cell({(x - drake.FX, y - drake.FY + 56): chr(col[y, x]) for y, x in zip(ys.tolist(), xs.tolist()) if y - drake.FY + 56 > 56}, True), me.x, me.y, lift=me.lift, shadow=False, z=.6)
def under(me, sc):
    T = me.mind.get('tail')
    if T is None: return False
    c = me.c; k = me.k; r = (16 if me.dir in ('up', 'down') else 19) * k - min(7, me.lift * .16); px = {}
    for (x, y, t), (x1, y1, t1) in zip(T.trail, T.trail[1:]):                                     # the line its hook left in the grass, it stands up again from the far end
        if t1 - t < 3 and math.dist((x, y), (x1, y1)) < 14:
            n = max(1, round(math.dist((x, y), (x1, y1))))
            for j in range(n): a, b = round(lerp(x, x1, j / n)), round(lerp(y, y1, j / n)); px[a, b] = 'g'; c.t - t < 26 and px.__setitem__((a, b + 1), 'g')
    sc.flat(Cell(px), 0, 0) if px else None; px = {(x, y): 'g' for x in range(-24, 25) for y in range(-3, 5) if (x / r) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}; o = 3 * k * (me.f if me.dir in ('left', 'right') else 0); px = {(round(x - o), y): v for (x, y), v in px.items()}
    for (x, y, z), w in zip(T.shown, thick(T.lv, T.s)): w = w * max(0, 1 - z / 34); z < 26 and [px.__setitem__((round(x - me.x + d), round(y - me.y) + e), 'g') for d in np.arange(-w, w + .6) for e in (0, 1, 2)[:2 + (w > 2)]]
    sc.flat(Cell(px), me.x, me.y); return True
HORNS = {2: dict(side=([(-3, -4, 1.4), (-9, -6.5, 1.2), (-16, -7.5, .3)],), front=([(4, -3, 1.4), (8, -6, 1.2), (12, -10, .3)],)),
         3: dict(side=([(-5, 0, 1.2), (-10, 1, .9), (-15, -1, .3)], [(-3, -5, 1.7), (-9, -8, 1.4), (-15, -9.5, 1), (-21, -13.5, .3)]), front=([(5, -1, 1.4), (10, -3, 1.1), (15, -4, .3)], [(3, -6, 1.8), (8, -9, 1.4), (12, -14, .3)]))}
def head(face, view, jaw, lv, st, size):             # the horns lie back along the neck; the head stays plain
    H = HORNS[lv]
    if view in ('side', 'away'): [skulls.horn(face, [(x * (.8 if view == 'away' else 1), y, r) for x, y, r in c]) for c in H['side']]
    else: [skulls.horn(face, [(x * m * (.75 if view == 'quarter' and m > 0 else 1), y, r) for x, y, r in c], under=view != 'back') for c in H['front'] for m in (-1, 1)]
    return face
def PEAK(level):                                     # it tightens, stands up behind him, comes down before him; he has long stopped when it has come in again
    c = Stage(); me = Drake(c, 74, 92, level); a = Foe(c, 234, 94); a.speed = 1.75; a.way = (140, 94); T = lambda: me.mind['tail']; LOW = P(COIL, squat=8, head=(0, -5, -5), pitch=2, mane=1.6, jaw=.3); ROAR = P(tilt=-9, squat=5, chest=(0, -2, 0), head=(0, -1, 4), pitch=-20, jaw=1, mane=1.8, rh=(4, 2, 0), lh=(4, 4, 0), ro=.18, lo=.18)
    def s():
        yield from me.stand(8); T().dpull = .05; yield from me.play(Key(LOW, 9, -1, 'both')); T().mode = 'arch'; T().t0 = c.t; yield from me.play(Key(LOW, 5), Key(ROAR, 9, 0, 'both')); me.tremble = 1; c.jolt = 3
        for i in range(17): w = math.sin(i * .8); me.p = P(ROAR, pitch=-22 + w * 3, head=(w * .6, -1, 4), jaw=1 if i < 14 else .5); yield
        me.tremble = 0; yield from me.play(Key(P(FALL, squat=9, jaw=1), 5, 1, 'hang')); yield from wait(max(0, 58 - c.t)); a.wreck(2.6, 16, 1); yield from me.play(Key(P(FALL, squat=10, jaw=1, head=(0, 2, -11)), 9)); yield from me.settle(14); yield from me.stand(144 - c.t)
    return c.film(s(), n=144)
