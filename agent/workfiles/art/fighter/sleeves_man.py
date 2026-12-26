# sleeves_man.py: the dancer: him with living ribbons at his wrists, and the four ways he leads them (cast, ring, wrap, blades)
from sleeves_fx import *
CLOTH = {1: ('WWy', 'yyb'), 2: ('rrw', 'rww'), 3: ('nnn', 'nnn')}; RIM = {1: 'b', 2: 's', 3: 'b'}
class Cuff(Gear):                                   # the sleeve lies close on the forearm and ends in the fist; what is still gathered hangs under it in folds, one a reach not yet let go
    def __init__(s, level): s.level = level; s.folds = 0
    def hand(s, at, ang, n, man):
        e = man.elbow[n]; d = math.dist(e, at) or 1; u, v = (at[0] - e[0]) / d, (at[1] - e[1]) / d; q = {}; p = (e[0] + u * max(0, d - 8), e[1] + v * max(0, d - 8)); w = (e[0] + u * (d - 3), e[1] + v * (d - 3)); bone(q, p, w, 4, 4.4, CLOTH[s.level][n])
        for j in range(s.folds): x, y = p[0] + u * (1 + j * 2.6), p[1] + v * (1 + j * 2.6); s_ = 1 if u >= 0 else -1; q.update({(round(x - v * s_ * i), round(y + abs(u) * i)): CLOTH[s.level][n][0 if i < 4 else 2] for i in (1, 2, 3, 4)}); q[round(x - v * s_ * 5), round(y + abs(u) * 5)] = RIM[s.level]
        return q
DANCE = Pose(sink=-4, lean=-.04, near=(-12, -5), far=(12, -6), feet=((-2, 0), (2, 0)))     # his stance: tall and narrow, fists low and wide, the cloth a train behind him
class Foe(Foe):                                      # its white flash is two frames, a stop included
    def draw(s, sc):
        s.lit_ = getattr(s, 'lit_', 0) + 1 if s.flash > 0 else 0
        if s.lit_ > 2: s.flash = 0
        super().draw(sc)
VIEW4 = ('right', 'down', 'left', 'up')
class Dancer(Him):
    """me.S: the ribbons, 0 near 1 far (level 3: 2, 3 float low behind him). me.cast(which, (ahead, depth, up), n) the whip, me.ring one frame of
    the wheel, me.wrap(which, foe, turns), me.blades the ribbons under his feet; me.deep how far toward the view his hands are"""
    def __init__(s, c, x, y, level):
        super().__init__(c, x, y, level, Cuff(level)); s.deep = [3, -3]; s.S = []; s.hot = {}; s.led = {}; m = s.man()
        for n in (0, 1) if level < 3 else (0, 1, 0, 1):
            hi = len(s.S) > 1; R = Ribbon(level, (-1 if hi else (-1, 1)[n]) * s.f, s.space(m.handat[n], n), seed=1 + len(s.S), **(dict(wide=4.8, long=(30, 24)[n], lift=.97, live=.3) if hi else dict(lift=.5, live=.5) if level == 3 else {})); R.roof = 9 if level == 3 and not hi else None; R.air = (15, 7)[n] if hi else None; s.S.append(R)
        for _ in range(50): s.flow()
    def space(s, q, n): return np.array((s.x + s.f * q[0], s.y + s.deep[n], s.lift - q[1] + s.deep[n] * TILT))
    def flow(s):
        m = s.man()
        for j, S in enumerate(s.S):
            n = j % 2; h = m.handat[n]; e = m.elbow[n]; d = math.dist(h, e) or 1; H = s.space((h[0] - (h[0] - e[0]) / d * 3, h[1] - (h[1] - e[1]) / d * 3 + 1), n)
            if j > 1: H = s.space((m.chest[0] - 5, m.chest[1] + (0, 3)[n]), 1); S.side = -s.f if not s.led.get(j) else S.side
            s.lead(j, S, H); S.idle = 0 if j in s.led else getattr(S, 'idle', 99) + 1; S.show = 1; S.slim = s.slim_ if S.idle == 0 and s.led[j].get('slim') else None
            if j not in s.led and (j > 1 or s.lift < 3): s.train(j, S, m)
            elif j < 2 and j not in s.led:
                go = abs(s.vx) > .8; S.side = (-1 if s.vx > 0 else 1) if go else (-1, 1)[n] * s.f; z = np.linspace(0, 1, N)[:, None]; S.P[:, :, 0] -= (min(3, abs(s.vx)) * .16 * z if go else 0) * (1 if s.vx > 0 else -1); S.P[:, :, 2] += (max(0, abs(s.vx) - 1.4) * .22 * z * (S.P[:, :, 2] < 11)) if go else 0
            S.step(H, None, wind=-.3); s.shed(S)
    def slim_(s, q): return 1.12 - .62 * np.clip(q / .7, 0, 1) + .75 * np.clip((q - .8) / .2, 0, 1)
    def train(s, j, S, m):                           # nothing asked of the cloth: standing it hangs from the fists and trails behind him, one long, one short, on a winding way; running it streams; at 3 two more stand up behind his shoulders, lining out
        h = m.handat[j % 2]; t = s.c.t; hx, hz = -h[0], max(3, -h[1]); cx, cz = -m.chest[0], -m.chest[1]; go = min(1, max(0, abs(s.vx) - .5) / 1.2); sw = math.sin(t * .09 + j * 1.7); S.side = -s.f
        still = [[(hx, 0, hz), (hx + 3, 2, 3), (hx + 8, 8, .6), (hx + 15, 7, .5), (hx + 21, 3, .8), (hx + 27, 5 + sw, 2.4 + sw)], [(hx, -3, hz), (hx + 2, -6, 3), (hx + 10, -11, .6), (hx + 20, -14, .5), (hx + 30, -12, .6), (hx + 37, -13 + sw, 1.6)],
            [(cx + 4, 0, cz + 1), (cx + 8, -2, cz + 7), (cx + 11 + sw, -2, cz + 15), (cx + 8 + 2 * sw, -2, cz + 22), (cx + 10 + 3 * sw, -2, cz + 29), (cx + 15 + 3 * sw, -2, cz + 32)], [(cx + 4, 0, cz - 1), (cx + 12, -2, cz + 1), (cx + 20, -2, cz + 5 + sw), (cx + 23 + sw, -2, cz + 12), (cx + 27 + 2 * sw, -2, cz + 17), (cx + 33 + 2 * sw, -2, cz + 17 + 2 * sw)]][j]
        if j > 1 and s.lift > 6: still = [(cx + 4 + i * (5, 6)[j - 2], -4, cz + (2, -2)[j - 2] - i * (.6, 2.2)[j - 2] + sw * i * .5) for i in range(6)]     # high up they hang behind him, his head stays free
        if go:
            w = lambda i: math.sin(t * .5 - i * 1.3 + j * 2) * i * .7
            run = [(hx, 0, hz)] + [(max(hx, 6) + i * 6, 0, hz + (2, 3, 2, 1, 1)[i - 1] + w(i)) for i in range(1, 6)] if j == 0 else [(hx, -3, hz), (2, -4, hz + 1)] + [(2 + i * 6, -4, hz + 3 + i * 1.6 + w(i)) for i in range(1, 5)] if j == 1 else [(u + .5 * (z - cz), y, z - .3 * (z - cz) + w(i) * .5) for i, (u, y, z) in enumerate(still)]
            still = [tuple(a + (b - a) * go for a, b in zip(p, q)) for p, q in zip(still, run)]
        C = curve(np.array(still, float), 12); d = np.concatenate(([0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1)))); q = np.linspace(0, d[-1], N); C = np.stack([np.interp(q, d, C[:, a]) for a in range(3)], 1); C = np.stack((s.x - s.f * C[:, 0], s.y + C[:, 1], np.maximum(.2, C[:, 2] + s.lift)), 1); S.want = d[-1]
        S.show = -1 if j > 1 else 1; S.guide = lambda k: band(C, S.width, BROAD); S.grip = (.26 if go < .5 else .4) * min(1, (S.idle + 1) / 14)
    def shed(s, S):                                 # threads of linen, sparks of the brass, stars off a quick hem
        if len(S.cline) < 2: return
        p, q = S.cline[-1][-1], S.cline[-2][-1]; v = p - q; f = float(np.linalg.norm(v))
        if f < 4 or random.random() > min(.45, f * .03): return
        k = {1: dict(g=.05, life=24, ramp='WWyy', shape='thread', sway=.5), 2: dict(g=.2, life=16, ramp='Wsoou', shape='drop', streak=0), 3: dict(g=.015, life=32, ramp='WWyip', shape='drop', sway=.4)}[s.level]; s.c.bit(p[0], s.y + (p[1] - s.y) * TILT, max(1, p[2]), v[0] * .2, v[1] * .1, v[2] * .15 + .5, k.pop('g'), k.pop('life'), k.pop('ramp'), drag=.93, **k)
    def lead(s, j, S, hand):
        q = s.led.get(j); S.guide = None; S.exact = None; S.bare = 1; S.over = False; S.fat += (1 - S.fat) * .3; S.turned = None; s.hot[j] = False
        if not q: return
        t0 = q['t']; q['t'] += 1; n, hold = q['n'], q['hold']; S.taut = q['taut']; q['held'] = max(0, t0 - n) / max(1, hold)
        if t0 >= n + hold:
            del s.led[j]; S.O = S.P - (S.P - S.O) * .3; z = np.linspace(0, 1, N)[:, None]; S.O[:, :, 2] -= q.get('snap', 0) * np.sin(z * 7) * z; S.O[:, :, 0] += q.get('snap', 0) * .6 * s.f * z; S.want = S.w.long; return
        S.bare = q.get('bare', 1); S.over = 'bare' in q; S.fat = q.get('fat', 1); S.turned = .1 + 1.1 * (t0 + 1) / n if q.get('turn') and t0 < n else None
        S.grip = q['grip'] if t0 < n else q['grip'] * (.8 * (1 - (t0 - n) / max(1, hold)) + .15 if not q.get('keep') else 1); S.guide = lambda k: q['fn'](hand, min(1, (t0 + k) / n)); s.hot[j] = t0 < n + 1 and q['hot']; S.want = S.out = (q['far'](hand) if callable(q['far']) else q['far']) or S.out
    def cast(s, j, end, n=5, high=11, via=None, hold=4, up=(0, 0, 1), how='hang', snap=.55, turn=True):     # the whip: a fold runs out to end (px ahead, depth, up); straight only when it cracks
        S = s.S[j]; e = (s.x + s.f * end[0], s.y + end[1], end[2]); v = via and (s.x + s.f * via[0], s.y + via[1], via[2]); S.side = 1 if end[0] * s.f > 0 else -1; way = lambda h: [h] + ([v] if v else []) + [e]
        def fn(hand, k): K = EASE[how](k) if k < 1 else 1; return unroll(way(hand), K, high * (1 - k * .5), S.width, up=up, ripple=3.2 * (1 - K), t=s.c.t * .6)
        s.led[j] = dict(t=0, n=n, hold=hold, grip=.92, snap=snap, fn=fn, hot=True, taut=1, turn=turn, far=lambda g: arclen(way(g)))
    def bow(s, j, end, n=5, hold=4, open=.72, flat=.72):     # swung over from behind him: one single bow of cloth, its end goes round over his head and down on what is struck
        S = s.S[j]; S.side = 1 if end[0] * s.f > 0 else -1; e = np.array((s.x + s.f * end[0], s.y + end[1], end[2]))
        def fn(h, k): K = EASE['hang'](k) if k < 1 else 1; a = math.pi * open * (1 - K); L = max(12, np.linalg.norm(e - h)) * (.45 + .55 * K); q['far'] = L * 1.12; u = math.atan2(e[2] - h[2], abs(e[0] - h[0])) + a; w = 1 if e[0] > h[0] else -1; T = np.array(h) + np.array((w * math.cos(u) * L, (e[1] - h[1]) * K, math.sin(u) * L)); m_ = (np.array(h) + T) / 2 + np.array((w * math.sin(u) * -.32, 0, math.cos(u) * .32)) * L * (1 - flat * K); T[2] = max(.5, T[2]); return band(bez([h, m_, T], np.linspace(0, 1, N)), S.width, BROAD)
        q = s.led[j] = dict(t=0, n=n, hold=hold, grip=.95, snap=.4, fn=fn, hot=False, taut=.7, far=20)
    def drape(s, j, foe, n=5, hold=12):              # too near: no crack, it falls over the shell in folds and hangs there
        S = s.S[j]; S.side = 1 if foe.x > s.x else -1; w = S.side; z = foe.high; Q = lambda h: np.array([h, ((h[0] + foe.x) / 2 - 2 * w, s.y, 4), (foe.x - 9 * w, s.y + 2, z + 1), (foe.x - 2 * w, s.y + 4, z + 7), (foe.x + 6 * w, s.y + 5, z + 3), (foe.x + 1 * w, s.y + 8, z), (foe.x - 6 * w, s.y + 9, z - 3), (foe.x - 5 * w, s.y + 10, 1)], float)
        def fn(h, k): C = curve(Q(h), 8); m_ = len(C); a = np.linspace(0, (m_ - 1) * (.35 + .65 * k), N); return band(np.stack([np.interp(a, np.arange(m_), C[:, i]) for i in range(3)], 1), S.width, BROAD)
        s.led[j] = dict(t=0, n=n, hold=hold, grip=.7, snap=0, fn=fn, hot=False, taut=.1, keep=True, far=lambda g: float(np.linalg.norm(np.diff(Q(g), axis=0), axis=1).sum()))
    def ring(s, j, ang, R0, bow=.9, hot=True, dip=0):
        S = s.S[j]; S.side = 1 if math.cos(ang - bow * .5) > 0 else -1; s.led[j] = dict(t=0, n=1, hold=0, grip=.8, fn=lambda h, k: spun(h, ang, R0, bow, S.width, dip), hot=hot, taut=.45, far=R0 * 1.08)
    def wrap(s, j, foe, turns, f0=0, f1=1, n=6, hold=400, fat=.36, way=1):      # round a foe: slanting bands that cross, gaps between them; f0 to f1 of the turns
        S = s.S[j]; S.side = 1 if foe.x > s.x else -1; q = s.led[j] = dict(t=0, n=n, hold=hold, bare=1, grip=.95, hot=False, taut=1, far=None, fat=fat, keep=True); S.foe = foe; turns = min(turns, 2.3 if foe.big else 1.7); r = 11.5 if foe.big else 8.5; mid = foe.high + (4 if foe.big else -1)
        def fn(h, k):
            f = max(.02, f0 + (f1 - f0) * k); F = np.array((foe.x, s.y + (foe.y - s.y) / TILT, foe.lift)); S.foe_y = F[1]; d = max(1.0, math.hypot(F[0] - h[0], F[1] - h[1])); a0 = math.atan2(h[1] - F[1], h[0] - F[0]) + 1.1 * way; around = turns * math.tau * r * f; q['far'] = L = d + around; q['bare'] = d / L
            step_ = lambda b: np.clip((b - (5.2 if way > 0 else 2.0)) / 3.1, 0, 1)     # on a small foe the bands lie level before it, one high, one low, the foe seen between; the cloth changes its height behind
            zz = lambda b: F[2] + mid + (4.6 * (1 - 2 * step_(b)) if turns > 1.2 else 1) + .5 * np.sin(b) if not foe.big else F[2] + mid + 6.5 * (1 - 2 * np.clip(b / (turns * math.tau), 0, 1)) + .6 * np.sin(b * 1.5 + .6); rr = lambda b: r * (.86 + .16 * np.sin(np.clip(b / (turns * math.tau), 0, 1) * math.pi))
            ring_ = lambda b: np.stack((F[0] + np.cos(a0 + way * b) * rr(b), F[1] + np.sin(a0 + way * b) * rr(b) * (.9 if foe.big else .6), zz(b)), -1)
            def line(u): t = np.clip(u / d, 0, 1)[:, None]; C = np.array(h) * (1 - t) + ring_(np.zeros(1)) * t; C[:, 2] -= np.sin(t[:, 0] * math.pi) * d * .12 * (1 - s.pull); on = u > d; C[on] = ring_((u[on] - d) / r); return C
            S.exact = line(np.linspace(0, L, max(20, int(L * 2.2)))); return band(line(np.linspace(0, L, N)), S.width, (0, .2, -.98))
        q['fn'] = fn
    pull = 0.0
    def loop(s, j, a, r, up=24, ahead=8, turns=1.2):  # he writes a loop over the grass before him; one frame of it, a where the end is
        S = s.S[j]; S.side = s.f; far = turns * math.tau * r * .86 + up * .6
        def fn(h, _): q = np.linspace(0, 1, N); z = np.clip((q - .16) / .84, 0, 1); b = a - turns * math.tau * (1 - z); R = r * (.72 + .28 * z); T = np.stack((s.x + s.f * (ahead + np.cos(b) * R), s.y + 5 * np.sin(b * .5), up + s.lift + np.sin(b) * R), 1); o_ = np.maximum(0, z - .80)[:, None] * turns * math.tau * r * .8; T = np.where(o_ > 0, T + (np.stack((s.f * np.cos(b), 0 * b, np.sin(b)), 1) * o_ * .75), T); t = np.clip(q / .16, 0, 1)[:, None]; return band(np.array(h) * (1 - t) + T * t, S.width, BROAD)
        s.led[j] = dict(t=0, n=1, hold=0, grip=.85, fn=fn, hot=True, taut=.6, far=far)
    def blades(s, k=1.0, wide=27, up=7):             # two ribbons stand to both sides of him like bent spring blades, their ends flat on the grass; one frame
        for j in (0, 1):
            S = s.S[j]; w = -1 if j == 0 else 1; S.side = w
            def fn(h, _, w=w, S=S): z = h[2]; q = np.linspace(0, 1, N); C = np.where((q < .8)[:, None], bez([h, (s.x + w * wide * 1.15 * k, s.y, z * 1.35 + up), (s.x + w * wide * k, s.y, .5)], np.minimum(1, q / .8)), bez([(s.x + w * wide * k, s.y, .5), (s.x + w * (wide + 13) * k, s.y + 2, .5)], np.maximum(0, (q - .8) / .2))); return band(C, S.width, BROAD)
            s.led[j] = dict(t=0, n=1, hold=0, grip=.95, hot=False, taut=.6, slim=True, far=lambda h, fn=fn: float(np.linalg.norm(np.diff(fn(h, 0)[:, 1], axis=0), axis=1).sum()), fn=fn)
    def loose(s, *js): [s.led.pop(j, None) for j in js or list(s.led)]; [setattr(S, 'want', S.w.long) for S in s.S]
    def tick(s): super().tick(); s.flow()
    def tip(s, j): p = s.S[j].P[-1, 1]; return p[0], s.y + (p[1] - s.y) * TILT, p[2]
    def layers(s):                                  # [(px, on whose ground, over it)]; nothing of the cloth ever lies over his head or trunk
        out = {}; s.dep_ = {}; m = s._m or s.man(); free = [(s.f * m.head[0], m.head[1] - 1 - s.lift, 8.5), (s.f * m.chest[0], m.chest[1] - s.lift, 5)]
        for j in sorted(range(len(s.S)), key=lambda j: s.S[j].P[:, 1, 1].mean()):
            S = s.S[j]; px, dep = S.draw(s.x, s.y); s.dep_.update({k: v for k, v in dep.items() if -k[1] + v * TILT > 1.5}); w = S.sheet(s.x, s.y) if s.hot.get(j) else {}; P_ = {}
            for k, v in px.items():
                if S.over and S.arc.get(k, 0) > S.bare + .02: fy = S.foe.y; key = fy, dep[k] >= (fy - s.y) / TILT
                else: key = s.y, dep[k] >= 0 and j < 2 and not any(math.hypot(k[0] - x, k[1] - y) < r for x, y, r in free)
                P_.setdefault(key, {})[k] = v
            if w: B = out.setdefault((s.y, False), {}); B.update({k: v for k, v in ink(w).items() if k not in B})
            for key, a in P_.items(): out.setdefault(key, {}).update({k: v for k, v in ink(a).items() if k not in px or k in a})
        return out
    def draw(s, sc):
        if s.hidden: return
        L = s.layers(); g = {}; dep = s.dep_
        for (x, y), d in dep.items(): k = x, round(d * TILT) + 1; g[k] = g.get(k, 0) + 1
        col = {}; [col.setdefault(x, []).append((y, n)) for (x, y), n in g.items()]; sh = set()     # under every part of the cloth, wide where much of it is over the place, open where it is thin or high
        for x, q in col.items(): n = sum(v for _, v in q); y = round(sum(a * v for a, v in q) / n + .8 * math.sin((x + s.x) * .35)); sh |= {(x, y + b) for b in (range(-1, 2) if n > 9 else (0, 1) if n > 5 else (0,)) if noise1(int(x + s.x) // 2, y + b, 7) > (.12 if b == 0 else .3)}
        sc.flat(Cell({k: 'g' for k in sh}), s.x, s.y); super().draw(sc)
        for (y, over), px in L.items(): sc.put(Cell(px, True), s.x, y, lift=y - s.y, shadow=False, z=.62 if over else -.5)
    def spin(s, n, turns, a0=0.0, how='both', dx=0, reach=0, sink=0, arms=13, up=8, hop=0, end=None, both=True, R0=None):      # he turns on his foot, the view with him; reach(i, k) or a number: how far the sleeves stand out
        s.calm = False; x = s.x; l0 = s.lift
        for i in range(n):
            k = EASE[how]((i + 1) / n); a = a0 + turns * math.tau * k; co, si = math.cos(a), math.sin(a); s.deep = [-7 * si, 7 * si]; s.x = x + dx * s.f * k; s.lift = l0 + hop * math.sin(math.pi * (i + 1) / n); air = s.lift > 2
            s.p = Pose(sink=sink - (1 if i % 8 < 4 else 0), lean=.08 * co, view=VIEW4[round(a / (math.pi / 2)) % 4], near=(-arms * co, -up - 3 * si), far=(arms * co, -up + 3 * si), feet=((-3 * co, -5 if air else 0), (3 * co, -8 if air else -3 if i % 8 < 4 and reach else 0)))
            r = reach(i, k) if callable(reach) else reach
            if r > 14: [s.ring(j, (a if j % 2 else a + math.pi) * s.f + (0 if s.f > 0 else math.pi) - .3 * (j > 1), r * (.8 if j > 1 else 1), hot=True) for j in range(len(s.S) if both else 2)]
            yield a
        s.deep = [3, -3]
def kill(f, way=1, power=1.8): f.wreck(power, 8, way)
