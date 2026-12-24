# sails.py: Burnt Sails, a level set: his wing skin burns off from the hem and pours down again from the hand; the fingers under it are blades. DRAKE_LOOK=sails python3 build.py show_levels
# st: a number a wing (level 3: mode * 100 + step, BURN POUR LIT; level 2: where the smoulder sits), then how the hem flaps, then (level 3) if we see his back. a wing's clock is ROUND frames, the left one half a turn late
from scene import *
import numpy as np
from drake import unit, around, cr, claws, smoothstep
FORM = {2: Form(1.6, size=1.02, head=2), 3: Form(2.1, size=1.02, head=3)}
mat('blade', 'krr', 1.4); mat('edge', 'kuss', .75); mat('sheet', 'kww', 1.4); mat('farblade', 'kww', 1.4); mat('faredge', 'kuu', 1.4)
BURN, POUR, LIT, ROUND, STEPS = 1, 2, 3, 144, 30
LONG = {2: (4.2, 16), 3: (6.6, 25)}                  # px a finger is longer than the picked one, degrees its end is hooked
RAISE, SPREAD, SIZE, HOOK = .24, (-24, -10, 4, 20), (1.05, .95, .92, .9), ((1.2, 1.3, 1.5, 1.5), (1, 1, .9, .35))
R, HUB, FAR, F_OPEN = {}, {}, set(), [0]      # HUB: a wing's hand and its fingers' lengths as he stands: the still skeleton is built last
def way_(k, t): return .5 + .34 * math.sin((k + t) * 2.9 + .6) + .16 * math.sin((k + t) * 5.3)      # one lazy wave over all fingers: the burn line must not break at one
def gone3(code, k, t, flap=0):                       # how much of the way from the hem to the hand is burnt off, 0 to 1
    mode, g = code // 100, code % 100 / STEPS; full = .03 + .08 * way_(k, t) + .02 * flap * math.sin(t * 9 + flap * 2)
    if mode == POUR: drip = .5 + .5 * math.cos(t * 12.6 + k * 1.7); g = 1 - max(0, min(1, (1 - g) * 1.4 - .4 * drip)) - .1 * max(0, .15 - g) / .15
    elif g: g = max(0, min(1, g * 1.25 - .25 * way_(k, t)))
    return full + (.84 - full) * g
BITE = {1: (.52, .40, .50), 2: (.45, .36, .46), 0: (.5, .2, .12)}
def eaten(code): return .5 + .65 * code / 20 if code <= 20 else .95 if code == 99 else 1.15 if code < 40 else .5 + .65 * (60 - code) / 20
def gone2(code, k, t, flap=0):                       # level 2: two bites a wing, eaten deeper by a smoulder, then grown half shut again. code 1 to 20 eats, 21 to 39 rests, 40 to 60 heals, 99 a blow's flare
    m, w, deep = BITE.get(k, (.5, .1, .05)); d = abs(t - m) / w; jag = .06 * (int(t * 15 + k) % 2); return .06 + (deep * eaten(code) * (1 - d ** 2.2) + jag if d < 1 else 0) + .03 * (flap % 2) * math.sin(t * 6)
def gone(lv, st, side, k, t): c = st[0 if side == 'R' else 1] if st else 0; f = st[2] if st else 0; return gone3(c, k, t, f) if lv == 3 else gone2(c, k, t, f)
def whole(st, side): return st and st[0 if side == 'R' else 1] % 100 > 12 and st[0 if side == 'R' else 1] // 100 != LIT      # is so much of it gone that hand and flank burn apart
def wing(w, F, lv, st, i):
    sail = w.open > .5; w.hem = lambda k, t: -.07 if lv == 3 and sail and k == 3 and not whole(st, w.name) else gone(lv, st, w.name, k, t); w.skin = 'sheet'; w.blade = w.spar; w.spar = None; w.cut = .07 if lv == 3 else .10
    if lv == 3 and w.open < 1 and len(w.tips) == 4:      # folded: a wide open hand from higher up the arm, so that green stands between bare fingers from the front too
        o = 1 - w.open; n = unit(np.cross(w.tips[0] - w.hub, w.tips[-1] - w.hub) + (0, 1e-4, 0)); up = (w.el - w.hub) * RAISE * o; w.hub = w.hub + up; w.tips = [w.hub + around((e - w.hub + up) * (1 + (SIZE[j] - 1) * o), n, SPREAD[j] * o) for j, e in enumerate(w.tips)]
    if lv == 2 and len(w.tips) == 4: w.tips = [w.tips[0], w.tips[1] * .55 + w.tips[2] * .45, w.tips[3]]      # one finger less: room for the bites
def mass(B, F, lv, i, P):
    more, hook = LONG[lv]; F.hems = {}
    F_OPEN[0] = max(w.open for w in F.arms.values()) > .5; FAR.clear(); FAR.update(side for side, w in F.arms.items() if w.far)
    for side, w in F.arms.items():
        n = unit(np.cross(w.tips[0] - w.hub, w.tips[-1] - w.hub) + (0, 1e-4, 0)); far = w.blade in ('farbone', 'farrib'); R[side] = max(np.linalg.norm(t - w.hub) for t in w.tips); m = len(w.tips); HUB[side] = w.hub, [np.linalg.norm(t - w.hub) for t in w.tips]
        for k, e in enumerate(w.tips):
            d = e - w.hub; l = np.linalg.norm(d); u = d / max(l, 1e-6); L = l + more * F.k * (.45 if far and lv == 3 else 1 if k < m - 1 or far else .7); N = 17 if lv == 3 else 13
            behind = lv == 3 and len(P.st) > 3 and P.st[3] and k == 3; h = hook * (-.4 if behind else lerp(lerp(HOOK[0][k], HOOK[1][k], F.q), 1, w.open) if lv == 3 and m == 4 else 1); p = [w.hub + u * l * .04, w.hub + around(u, n, -h * .26) * L * .40, w.hub + around(u, n, -h * .30) * L * .72, w.hub + around(u, n, h * .30) * L]
            p[3][2] = max(p[3][2], .8); line = cr([V(*q) for q in p], N); th = w.thick * (.95 if lv == 3 else .88) * (.8 if far else 1); rad = np.interp(np.linspace(0, 1, N), (0, .35, .62, .78, 1), (.6 * th, .75 * th, (1.15 if lv == 3 else .9) * th, (.8 if lv == 3 else 1.15) * th, .05 if lv == 3 else .15)); T = np.column_stack([line, rad]); cut = 12 if lv == 3 else 10
            B.tube(f'spar{side}{k}', T[:cut + 1], 'farblade' if far else 'blade', f'fan{side}', 2); B.tube(f'tip{side}{k}', T[cut:], 'faredge' if far else 'edge', f'fan{side}', 2)
        if lv == 3 and st_(P, side) // 100 in (BURN, POUR) and st_(P, side) % 100 > STEPS * .4: B.drop(f'skin{side}{m + 2}')
    if lv == 3 and (a := smoothstep((-P.tilt - 14) / 20) * (1 - F.q)) > 0: rearing(B, F, a)
    for p in B.p:
        if p.kind == 'skin': F.hems[p.name] = p
def rearing(B, F, a):                                # reared up, seen from the front: haunches that crouch and a tail that curls up beside him, or he stands there like a man
    for side, s in (('R', -1), ('L', 1)):
        p = B.get(f'leg{side}'); h, f = p.pts[0, :3], p.pts[-1, :3]; q = np.column_stack([cr([h, (h + f) / 2, f], 5), np.interp(range(5), (0, 2, 4), p.pts[:, 3])]); to = np.array([(*(h + (s * 1, 0, 0)), 3.8), (*(h * .5 + f * .5 + (s * 5.5, 5, 6.5)), 3.3), (*(f * .7 + h * .3 + (s * 4.5, 2, 1.5)), 2.3), (*(f + (0, -2, 2.4)), 1.5), (*f, 1.6)])
        p.pts = q * (1 - a) + to * a; p.mat = 'limb' if a > .4 else p.mat
        if a > .6: claws(B, f'toe{side}', f + (0, .5, 0), (s * .25, .8, -.45), 1.9, 'claw', 3)
    p = B.get('tail'); q = cr(p.pts, 12); x, y, z, r0 = q[0]; to = cr([(x, y, z, r0), (8, y - 2, z * .55 + 1, 3.4), (17, y, 3, 2.7), (26, y + 3, 2.2, 2.1), (32, y + 5, 6, 1.6), (31, y + 5, 11.5, 1.1), (26.5, y + 5, 12.5, .4)], 12); p.pts = q * (1 - a) + to * a
def st_(P, side): return P.st[0 if side == 'R' else 1] if P.st else 0        # a pose's or an actor's
def colour(c, part, m, v, p, lv, st, i, x, y):
    if part.startswith('spar'):                      # the burn line runs on over the fingers: one arc of fire from arm to hem's end
        code = st[0 if part[4] == "R" else 1] if st else 0; s = code % 100
        if lv < 3 or code // 100 != BURN or not 1 < s < STEPS - 1 or c == 'k': return None
        hub, ls = HUB[part[4]]; k = min(int(part[5]), len(ls) - 1); d = np.linalg.norm(V(*p) - hub) - ls[k] * (1 - (gone(lv, st, part[4], k, .0) + gone(lv, st, part[4], max(0, k - 1), 1.0)) / 2)
        return 'o' if -2.8 < d < .8 else None
    if not part.startswith('skin'): return None
    if c == 'k': return None
    side, k = part[4], int(p[2]); t = p[0] / (p[1] + 1e-4); g = gone(lv, st, side, k, t); d = (1 - p[1]) * R[side] * (1 - g)
    if lv == 2:
        at = st[0 if side == 'R' else 1] if st else 0; m, w, _ = BITE.get(k, (.5, 0, 0)); hot = 1 <= at <= 20 or at == 99
        if k == 0 or not w or abs(t - m) > w * 1.1: return None
        return ('s' if hot and math.sin(t * 11 + at * .8 + k) > .75 else 'o' if hot else 'k') if d < (2.2 if hot else 1.7) else None
    code = st[0 if side == 'R' else 1] if st else 0; mode, s = code // 100, code % 100
    if mode == LIT:                                  # light runs through the skin from the hand to the hem
        if (far := p[1] - (.45, .8, 9)[min(s, 3) - 1]) > 0: return 'r' if far < .12 else None
        return 's' if d > R[side] * .42 and s > 2 else 'o'
    if mode == POUR: return 'r' if d < 2.4 + 8 * s / STEPS else None
    if k == 3 and F_OPEN[0] and s <= 12: return None
    if s: return ('u' if side in FAR else 'o') if d < (1.3 if side in FAR else 2.4) else None
    return 'k' if d < 1.2 and not (k == 3 and F_OPEN[0]) else None
def clock(t):                                        # a full round of one wing: burns 78 frames, bare 24, pours 22, whole 20
    t %= ROUND
    if t < 78: return BURN * 100 + 1 + round((STEPS - 1) * (t / 78 * .8 if t < 66 else .677 + .323 * (t - 66) / 12))
    if t < 102: return BURN * 100 + STEPS
    return poured((t - 102) / 22) if t < 124 else 0
def poured(u): u = 1 - min(1, u); return POUR * 100 + round(STEPS * u * u)
class Rag:                                           # a torn piece of burning skin, one flag: ink round it, wine cloth, one orange edge, its end in two tails; thrown fast, slows, sinks swaying, burns up from its end
    z = -2                                           # behind him: never over his face
    def __init__(s, x, y, up, vx, vu, long, wide, life, ang, spin=0, g=.05, drag=.88): s.x, s.y, s.up, s.vx, s.vu, s.long, s.wide, s.life, s.ang, s.spin, s.g, s.drag = x, y, up, vx, vu, long, wide, life, ang, spin, g, drag; s.t = 0; s.seed = random.randrange(99)
    @property
    def done(s): return s.t >= s.life or s.up < 3
    def step(s): s.t += 1; s.x += s.vx + math.sin(s.t * .16 + s.seed) * .3 * min(1, s.t / 14); s.up += s.vu; s.vx *= s.drag; s.vu = max(-.55, s.vu * s.drag - s.g); s.ang += s.spin * s.drag ** (s.t * .35)
    def draw(s, sc):
        k = s.t / s.life; l = s.long * (1 - max(0, k - .4) / .6 * .75); ph = s.t // 2 * .5 + s.seed; big = s.wide > 4
        def cloth(u, v):                             # u from the held end to the torn one
            u += s.long / 2; q = u / l
            if not 0 <= q <= 1: return
            v -= math.sin(u * .42 - ph) * (.4 + 2 * q) * (s.wide / 6); h = s.wide / 2 * (.62 + .6 * math.sin(math.pi * min(1, q * .8 + .1))) if big else s.wide * .62 * (1 - q * .85)
            if abs(v) > h or big and q > .62 and abs(v + .3) < (q - .62) * s.wide * .75: return
            if big and s.t < 7: return 'o' if s.t < 4 or v > .5 else 'r'      # still lit through as it leaves the hand
            return 'o' if v > (h - 1.6 if big else -.6) or q > 1 - 1.7 / l and k > .1 else 'r' if big and -.2 < v < .9 and q < .55 else 'w'
        px = shape(cloth, round(s.ang / 15) * 15, (s.long * .6 + 2, s.wide + 2))
        if len(px) > 7: sc.put(Cell(ink(px), True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def flame(h, w, lean, ph):                # a tongue of fire on its root 0,0: narrow foot, belly low, a tip that whips; ink round it
    px = {}
    for j in range(round(h)):
        q = j / h; half = w * (math.sin(math.pi * min(1, .22 + q * .9)) ** .8) * (1 - q * .35); mid = lean * q * q * h * .5 + math.sin(q * 4.2 - ph) * w * .55 * q
        for x in range(math.floor(mid - half), math.ceil(mid + half) + 1):
            if abs(x - mid) <= half + .15: px[x, -j] = 's' if abs(x - mid + .3) < half * .45 and .08 < q < .55 and h > 5 else 'r' if x - mid > half * .5 and h > 6 else 'o'
    return ink(px)
def hems(me, side):                                  # -> [(px round his feet of a place on the hem, the way out from the hand)]
    F = me.F; out = []
    for name, p in F.hems.items():
        if name[4] == side and len(p.hem) > 8:
            for j in (2, 5, 8, 11): x, y, _ = F.S(p.hem[j]); a, b, _ = F.S(p.hub); out.append(((x, y), (x - a, y - b)))
    return out
H7 = lambda a, b: noise2(a, b, 7)
def licks(me, sc):                                   # level 2: small tongues that stand in the two bites, one after the other
    t = me.c.t
    for j, side in enumerate('RL'):
        code = st_(me, side)
        if not (3 < code < 20 or code == 99): continue
        q = [me.F.S(p.hem[round(BITE[k][0] * 14)])[:2] for n, p in me.F.hems.items() if n[4] == side and len(p.hem) > 8 and (k := int(n[5:])) in (1, 2)]
        for n in range(3):
            a = t + n * 4 + j * 3; c, k = a // 16 % 9, a % 16; h = (2, 3, 4, 5, 6, 7, 7, 6, 6, 5, 4, 3, 2, 0, 0, 0)[k] * (.8 + .8 * H7(c, n + j))
            if h < 2 or not q: continue
            x, y = q[int(H7(c + 31 * j, n + 5) * len(q))]; sc.put(Cell(flame(h, 1.2 + h * .09, -me.vx * .35 - .15, a * .7), True), me.x + x, me.y - 1, lift=me.lift - y - 1, shadow=False, z=1.5)
FLAKE = {2: ((5, 2.4), (7, 2.8)), 3: ((11, 4.4), (8, 3), (6, 2.6))}      # long and wide, the big one first
def flake(me, side, n=0, vx=0, vu=.2, age=0):
    q = hems(me, side)
    if not q: return
    (x, y), (a, b) = q[random.randrange(len(q))]; long, wide = FLAKE[me.level][n % len(FLAKE[me.level])]; r = Rag(me.x + x, me.y + 1, me.lift - y, vx + a * .02, vu, long, wide, 20 + 2 * long, random.randrange(360), random.choice((-1, 1)) * 7, g=.03, drag=.94); me.mind['rags'].append(r); [r.step() for _ in range(age)]
def tear(me):                                        # both sails go at once in three big rags a wing (from the side two of the far one), up and back and clear of the fingers in eight frames
    side_on = me.dir in ('left', 'right'); F = me.F
    for side in 'RL':
        w = F.arms[side]; a = F.S(w.hub)[0]; far = side_on and w.far
        for n, e in enumerate((w.tips[0], w.tips[1], w.tips[-1])):
            if far and n == 2: continue
            x, y, _ = F.S(w.hub + (e - w.hub) * .6); out = -me.f if side_on else (1 if a > 0 else -1); vx = out * ((3, 8.4) if far else (5.2, 6, 4.6) if side_on else (2.6, 4.3, 5.2))[n]; vu = ((6.8, 4.6) if far else (5, 2.4, .5) if side_on else (5.6, 3.4, .9))[n]
            me.mind['rags'].append(Rag(me.x + x, me.y, me.lift - y, vx, vu, (20, 17, 14)[n], (8, 7, 6)[n], ((30, 26, 22) if side_on else (40, 34, 28))[n] + random.randrange(4), math.degrees(math.atan2(vu, -vx)), out * (2, -3, 3)[n], g=.075))
def shed(me, wait=0):
    if me.c.t - me.mind.get('shed', -99) > 62: me.mind['shed'] = me.c.t + wait
GLOW = 6                                             # frames the skin stands lit before it tears
def live(me):
    m = me.mind; t = me.c.t; fast = math.hypot(me.vx, me.vy); rags = m.setdefault('rags', []); [r.step() for r in rags]; m['rags'] = rags = [r for r in rags if not r.done]
    if me.level == 2:
        hot = t - m.get('flare', -99) < 9; q = lambda a: 1 + a * 20 // 52 if a < 52 else 21 if a < 80 else 40 + (a - 80) * 20 // 30 if a < 110 else 0
        me.st = ((99, 99) if hot else (q((t + 36) % 144), q((t + 108) % 144))) + ((t // (3 if fast > .4 else 12)) % 2,)
        if t % 72 == 30 or fast > 2 and t % 14 in (0, 4): flake(me, 'RL'[t // 72 % 2], t, vx=-me.vx * .2, vu=.4)
        return
    at = 40 + (18 if me.dir in ('left', 'up') else 0) * (m.setdefault('dir', me.dir) in ('left', 'up')); c = [clock(t + at), clock(t + at + ROUND // 2)]; k = t - m.get('shed', -9999); own = m.get('own')
    if own is not None: c = list(own)
    elif 0 <= k < GLOW: c = [LIT * 100 + k + 1] * 2
    elif GLOW <= k < 34: c = [BURN * 100 + STEPS] * 2
    elif 34 <= k < 200:
        for j in (0, 1):
            if k < 49: c[j] = poured((k - 34) / 10)
            elif m.get(('back', j)) != m['shed']:
                if c[j] // 100 == BURN and c[j] % 100 > 2: c[j] = 0
                else: m['back', j] = m['shed']
    me.st = (*c, t // 2 % 4 if fast > 1.5 else t // 4 % 4 if fast > .3 else 0, int(me.dir == 'up'))
    if k == 0 and own is None and 'high' not in m: m['blaze'] = t
    if t == 0: me.raw(); [flake(me, 'RL'[n % 2], n, age=6 + 11 * n) for n in range(2)]
    if me.F is None or not hasattr(me.F, 'hems'): return
    if k == GLOW and own is None or m.pop('torn', 0): tear(me)
    gap, when = (34, (0, 4)) if fast > 1.5 else (46, (0, 6))
    for j, side in enumerate('RL'):
        if 'high' not in m and c[j] // 100 == BURN and 3 < c[j] % 100 < STEPS - 2 and (a := (t + 22 * j) % gap) in when: flake(me, side, when.index(a), vx=-me.vx * .25, vu=.45)
def blaze(me, sc, n=16):                             # behind him: the whole hem of both sails stands in thin flames, up in 5 frames, blown off at the end
    n = me.mind.get('long', n); k = me.c.t - me.mind.get('blaze', -99); top = me.mind.get('high', 9)
    if not 0 <= k < n: return
    up = min(1, (k + 1) / 5) * (1 if k < n - 5 else (n - k) / 6)
    for side in 'RL':
        w = me.F.arms[side]; line = cr([w.el, w.wr, w.tips[0]], 8); q = [v for v in hems(me, side) if v[1][1] < 6 or abs(v[1][0]) > 12]; q += [z for v in line for z in 2 * [(me.F.S(v)[:2], (0, 0))]]
        for n_, ((x, y), (a, b)) in enumerate(q):
            if n_ % 2: continue
            h = top * up * (.55 + .7 * H7(n_ + ord(side), k // 3)); sc.put(Cell(flame(h, 1.1 + h * .12, .25 * (1 if a > 0 else -1), k * .9 + n_ * 2), True), me.x + x - a * .06, me.y - 1, lift=me.lift - y - 3 + max(0, k - n + 5) * 2, shadow=False, z=-2)
def blow(me, foe, way, size):
    if me.level == 2:
        if me.mind.get('flare') != me.c.t: me.mind['flare'] = me.c.t; [flake(me, s, n, -way * random.uniform(.8, 1.8), .9) for n, s in enumerate('RLRL')]
    elif size >= 1.2 and me.c.t - me.mind.get('shed', -99) > 62: shed(me, 1)
    elif me.mind.get('hit') != me.c.t: me.mind['hit'] = me.c.t; [flake(me, s, n, -way * random.uniform(1, 2.6), 1.1) for n, s in enumerate('RLR')]
def under(me, sc):
    blaze(me, sc) if me.level == 3 else licks(me, sc)
    return False
def over(me, sc): [r.draw(sc) for r in me.mind.get('rags', ())]
REARED = P(SAIL, squat=9, tilt=-42, rf=(6, 5, 0), lf=(6, 5, 0), head=(0, 5, 12), pitch=4)
HANG = P(REARED, squat=5, tilt=-46, head=(0, 2, 13), pitch=-14, rh=(12, -10, 48), lh=(12, -10, 48))
DROP = P(REARED, squat=7, tilt=-22, head=(0, 5, 6), pitch=-4, rh=(12, 12, 13), lh=(12, 12, 13), ro=.7, lo=.7)
LAND = P(FALL, tilt=4, squat=9, head=(0, 2, -4), pitch=0, rh=(5, 10, 0), lh=(5, 10, 0), rf=(3, 0, 0), lf=(3, 0, 0), tail=(0, 0, 0))
def PEAK(level):                                     # he rears, both sails whole; the hems stand in flames; light runs through the skin and stays; it tears off in six rags; eight bare blades; he hangs, drops, new skin snaps down
    c = Stage(); me = Drake(c, 108, 92, level, 'down'); m = me.mind
    def heal():
        was = list(me.st[:2])
        for i in range(12): m['own'] = [POUR * 100 + round(v % 100 * (1 - (i + 1) / 12) ** 2) if v else 0 for v in was]; yield
        m['own'] = [0, 0]
    def roar(n, skin=None):
        for i in range(n):
            w = math.sin(i * .9); me.p = P(REARED, pitch=REARED.pitch + w * 3, head=(w * .7, 5, 12), rh=(14, -8, 44 + w * 1.5), lh=(14, -8, 44 + w * 1.5)); me.calm = False
            if skin: m['own'] = [skin(i)] * 2
            yield
    def s():
        c.go(calm()); yield from me.stand(12); c.go(heal()); yield from me.play(Key(RISE, 9, 0, 'both')); yield from me.play(Key(P(REARED, jaw=.2, pitch=12), 10, 0, 'out'), Key(P(REARED, jaw=.3, pitch=12), 3))
        m['high'] = 21; m['long'] = 24; m['blaze'] = c.t; me.tremble = 1; yield from roar(12, lambda i: BURN * 100 + 2 + round(7 * EASE['into']((i + 1) / 12))); yield from roar(12, lambda i: LIT * 100 + 1 + i)
        m['torn'] = 1; c.jolt = 4; yield from roar(4, lambda i: BURN * 100 + STEPS); me.tremble = 0; yield from roar(22)
        yield from me.play(Key(HANG, 4, 0, 'out'), Key(HANG, 2), Key(DROP, 2, 0, 'line'), Key(LAND, 2, 0, 'line')); c.jolt = 5; [c.puff(me.x + d * (24 + 7 * j), me.y - 2, 1, 5.5 - 1.2 * j, 'uuwww', 8 + 2 * j, vx=d * (1.6 + .6 * j), vu=.2, wait=j, z=-2) for d in (-1, 1) for j in range(3)]; yield from me.play(Key(P(LAND, squat=11, jaw=.4), 3), Key(P(LAND, jaw=.2), 4)); c.go(pour()); yield from me.settle(14); yield from me.stand(20)
    def pour():
        for i in range(12): m['own'] = [poured((i + 1) / 12)] * 2; yield
        for _ in range(12): yield
        while c.t < 143: smoulder(); yield
    def smoulder(): u = (c.t - 122) % 144; m['own'] = [BURN * 100 + 1 + round(u * .5), 0]      # one wing burns as he stands, over the loop's seam
    def calm():
        for _ in range(12): smoulder(); yield
    return c.film(s(), n=144)
