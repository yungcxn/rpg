# tellymix.py: the old Screen, On its Cable with He Comes Out as its heavy held (plans/form-zombie.txt page 3). light, light held, heavy tapped are tellycable.py's, not shown anew.
# Heavy held: he heaves the set down before him and leans back on the cable, who is in there wants out: a stage a level, a hand, an arm, to the waist. it claws the ground, it drags the set on, it takes hold of who
# comes too near and strikes nobody yet. Let go: it comes out whole and runs through all of them, a stage further and harder, and goes home into the glass as noise
from tellyout import *
from tellycable import Orbit, light, _smash
import tellycable
FACE = {1: '''
..kkkkk..
.kWWWWWk.
kgWWWWWWk
kgWWkWWkk
kgWkkWkkk
kkgWWWWWk
.kgWWWkWk
..kkgkkkk
..kggkkgk
...kkWgk.
.....kk..''', 2: '''
...kkkkk..
.kkkkkkkk.
kkgkkkkgWk
kkkkkgWWWk
kkgkkWWkkk
kkkkkWkkkk
kkgkkWWWWk
kkkkkgWWkk
kkgkkgkkkk
kkkkkkgkgk
kkgk.kgWk.
kkk...kk..'''}
FACE = {L: {(x, y): v for y, r in enumerate(q.strip('\n').split('\n')) for x, v in enumerate(r) if v != '.'} for L, q in FACE.items()}
MAN = {1: dict(k=1.1, S=40, arm=6.8, neck=(3.4, 4)), 2: dict(k=1.28, S=48, arm=9.5, neck=(4, 4))}
def lines(g, t, tear=0.0, seed=0):                    # it is a picture still: a dark line rolls down it, a strip of it slips now and then; tear 0 to 1: it comes apart in strips
    out = {}
    for (x, y), v in g.items():
        roll = (y - t // 2 + seed) % 7 == 0; band = noise2(y // 3, t // 3, 9 + seed); off = (2 if band > .94 else -2 if band < .04 else 0) + (round((noise2(y // 2, t // 2, 4 + seed) - .5) * 30 * tear ** 1.6) if tear else 0)
        if tear and (noise2(y // 2, t // 3, 5 + seed) < tear * .85 - .1 or noise2((x + off) // 4, y, t // 2) < tear * .4): continue
        out[x + off, y] = 'W' if v == 'Z' else 'k' if v == 'Q' else {'W': 'g', 'g': 'k'}.get(v, v) if roll else v
    return out
def bone(g, p, q, w0, w1, dark):                      # one limb by itself: its lit edge upper left, a dead green body, ink round it
    h = {}; limb(h, p, q, w0, w1, 'ggk' if dark else 'Wgg'); g.update(ink(h))
def man(L, s, t, lean=.5, air=0.0, fall=0.0, grip=0.0):
    """who runs, its feet by the way it went: a foot on the ground stays where it is. s px gone, lean of the trunk, air 0 to 1: it lies in the air as it comes out of the glass or goes in, fall 0 to 1: its legs go from
    under it, grip 0 to 1: both hands on what is before it"""
    M = MAN[L]; k = M['k']; S = M['S']; u = (s / S) % 1; g = {}; a = S * .19; hip = (0, -12.2 * k + 1.1 * k * math.cos(math.tau * 2 * (u - .2)) * (1 - air) + 6 * k * fall); ln = lerp(lean, 1.5, air); sh = (hip[0] + 9.6 * k * math.sin(ln), hip[1] - 9.6 * k * math.cos(ln))
    def foot(p):
        p %= 1
        if p < .4: x, y, toe = lerp(a, -a, p / .4), 0, lerp(-.35, .5, max(0, p / .4 * 2 - 1)) if p > .2 else -.1
        else: r = (p - .4) / .6; x = lerp(-a, a, r ** 1.2) - 2 * k * math.sin(r * math.pi) * (r < .5); y = -8.5 * k * math.sin(math.pi * r ** .8); toe = lerp(1.2, -.4, r)
        return (lerp(hip[0] + x, hip[0] - 11 * k, max(air, fall * .8)), lerp(-1 + y, hip[1] + 2.5 * math.sin(p * math.tau), air)), lerp(toe, 1.4, air)
    def leg(p, dark):
        ft, toe = foot(p); w = 6.7 * k; A, B = joint(hip, ft, w, w, 1), joint(hip, ft, w, w, -1); kn = max((A, B), key=lambda e: e[0]); d = math.dist(hip, ft)
        if d > 2 * w: ft = tuple(lerp(i, j, 2 * w / d) for i, j in zip(hip, ft))
        bone(g, hip, kn, 3 * k, 2.2 * k, dark); bone(g, kn, ft, 2.1 * k, 1.5 * k, dark); bone(g, ft, (ft[0] + 3 * k * math.cos(toe), min(0, ft[1] + 3 * k * math.sin(toe))), 1.7, 1.2, dark)
    def arm(p, dark, at):
        w = M['arm']; c, z = math.cos(p * math.tau), math.sin(p * math.tau)
        if L == 1: h = (at[0] - 11 - 1.5 * c, at[1] + 3.5 + 3 * z)      # his hang behind him, dead, thrown about by the run
        else: h = (at[0] + 4 + 13 * c, at[1] + 8 - 4 * z)              # hers row through who is in the way
        out = (at[0] + 1.75 * w, at[1] + 3 + (3 if dark else 0)); h = tuple(lerp(i, j, max(air, fall, grip)) for i, j in zip(h, (out[0], out[1] + (0 if dark else 4) * grip))); A, B = joint(at, h, w, w, 1), joint(at, h, w, w, -1); el = max((A, B), key=lambda e: e[1]); d = math.dist(at, h)
        if d > 2 * w: h = tuple(lerp(i, j, 2 * w / d) for i, j in zip(at, h))
        bone(g, at, el, 2.3 * k, 1.9 * k, dark); bone(g, el, h, 1.9 * k, 1.4 * k, dark); v = math.atan2(h[1] - el[1], h[0] - el[0]); q = {}
        for e in (-.7, 0, .6): [q.__setitem__((round(h[0] + math.cos(v + e * .8) * r), round(h[1] + math.sin(v + e * .8) * r)), 'g' if dark else 'W') for r in range(1, 4 + (L > 1))]
        g.update(ink(q))
    leg(u + .5, True); arm(u, True, (sh[0] + 1, sh[1] + 1)); h = {}; W = curve([hip, (lerp(hip[0], sh[0], .5) - 1.5 * k, lerp(hip[1], sh[1], .5) - .5), sh]); n = len(W)
    for i, (x, y) in enumerate(W):                    # the trunk: thin at the hip, its ribs dark across it
        w = lerp(3, 5.6, i / n) * k; nx, ny = math.cos(ln), math.sin(ln); e = -w / 2
        while e <= w / 2: h[round(x + nx * e), round(y + ny * e)] = 'k' if i > n * .35 and i // 2 % 4 == 0 and e > -w * .1 else 'W' if e < -w * .26 else 'g'; e += .5
    g.update(ink(h)); leg(u, False); hx, hy = sh[0] + M['neck'][0] * k * lerp(.7, 1.2, ln / 1.5), sh[1] - M['neck'][1] * k * lerp(1.1, -.1, ln / 1.5) + .8 * math.sin(u * 2 * math.tau); F = FACE[L]; w, b = max(x for x, _ in F) // 2, max(y for _, y in F) // 2 + 1
    if L == 2:                                        # her hair stands behind her in the wind
        q = {}
        for j in range(7):
            l = (9, 13, 11, 15, 12, 14, 9)[j]
            for r in range(l): y = hy - 5 + j * 1.6 + r * .12 + (1.4 + r * .13) * math.sin(r * .42 - s * .16 + j * .9); q[round(hx - 2 - r), round(y)] = 'g' if (r + j * 3) % 6 == 0 else 'k'; r < l * .6 and q.setdefault((round(hx - 2 - r), round(y) + 1), 'k')
        g.update(q)
    g.update({(round(hx) + x - w, round(hy) + y - b): v for (x, y), v in F.items()}); arm(u + .5, False, (sh[0] - 1, sh[1] + 1.5)); return g
def beast(s, t, air=0.0):                             # the black one, longer than he is, on all fours: only its edge is lit, and its two eyes
    S = 66; u = (s / S) % 1; g = {}; c = math.cos(math.tau * (u - .1)); hip = (-17 + 3 * c, -17 - 2 * c); sh = (9 - 2 * c, -21 + 2.5 * math.sin(math.tau * u)); a = S * .15; T = 'gkk'
    def limb4(p, at, lead, front, dark):
        p %= 1
        if p < .3: x, y = lerp(a, -a, p / .3), 0
        else: r = (p - .3) / .7; x = lerp(-a, a, r ** 1.1); y = -11 * math.sin(math.pi * r ** .85)
        ft = (at[0] + lead + x, -1 + y); U, F = (15, 16) if front else (13, 14); A, B = joint(at, ft, U, F, 1), joint(at, ft, U, F, -1); el = min((A, B), key=lambda q: q[1]); h = {}; limb(h, at, el, 4.6, 3.6, T if not dark else 'kkk'); limb(h, el, ft, 3.6, 2.2, T if not dark else 'kkk')
        for e in (-.5, .1, .7): [h.__setitem__((round(ft[0] + math.cos(e) * r), round(min(0, ft[1] + math.sin(e) * r))), 'W' if r == 5 and not dark else 'k') for r in range(1, 6)]
        g.update(h)
    limb4(u + .12, hip, 1, False, True); limb4(u + .62, sh, 7, True, True); W = curve([hip, (-5, -26 - 2.5 * c), sh, (sh[0] + 6, sh[1] + 1)]); n = len(W)
    for i, (x, y) in enumerate(W): w = lerp(7, 11, i / n); [g.__setitem__((round(x), round(y + e / 2)), 'g' if e < -w * .8 or (i // 4 % 4 == 0 and -w * .5 < e < 1) else 'k') for e in range(-round(w), round(w) + 1)]
    limb4(u, hip, 1, False, False); limb4(u + .5, sh, 7, True, False); hx, hy = sh[0] + 13, sh[1] + 3 + math.sin(math.tau * u)
    for x in range(-7, 8):
        for y in range(-6, 8):
            q = math.hypot(x / 6.6, y / (5.6 if y < 0 else 6.6 - .4 * x))
            if q <= 1: g[round(hx + x), round(hy + y)] = 'W' if abs(abs(x - 2.5) - 2.5) < .8 and -2 < y < 1.5 else 'g' if q > .78 and x + y < -3 else 'k'
    return g
def runner(L, q, t): return beast(q / math.tau * 66, t) if L == 3 else man(L, q / math.tau * MAN[L]['S'], t)
AT = {1: 27, 2: 33, 3: 35}                            # how far before him it stands: he has it on the cable as one has a dog
FAR = {1: 48, 2: 72, 3: 60}; FAST = {1: 5.0, 2: 5.8, 3: 5.8}
HOLD = [P(near=(8, -10), far=(6, -8), lean=-.16, sink=2, feet=((-4, 0), (4, 0))), P(near=(7, -10), far=(5, -8), lean=-.27, sink=2.6, head=(-1, 0), feet=((-4, 0), (6, 0))), P(near=(6, -11), far=(4, -8), lean=-.38, sink=3.2, head=(-1, 0), feet=((-4, 0), (7, 0)))]
class Held(Guest):                                    # the one of tellyout, its lines never of the grass's own green
    def draw(s, sc, t):
        if s.job: a, b, n, i, how = s.job; i += 1; s.q = a.mix(b, EASE[how](i / n)); s.job = (a, b, n, i, how) if i < n else None
        q = s.q
        if not q.a and not q.b and q.out < 1: return
        x, y = s.at(); f = s.me.f; low = s.base(); g = {(a * f, b): v for (a, b), v in lines(s.shape(t), t).items() if a >= -SCREEN[s.L] and b <= low + 1}; r = max(q.out, *(h[0] for h in (q.a, q.b) if h))
        if q.out > 8 or q.a and q.a[1] > low - 6: sc.flat(Cell({(a * f, b): 'g' for a in range(2, round(r) + 5) for b in range(-2, 3) if ((a - r * .5) / (r * .5 + 4)) ** 2 + (b / 2.4) ** 2 <= 1}), round(x), round(y + low))
        sc.put(Cell({(a, math.floor(b - low + .5)): v for (a, b), v in g.items()}, True), round(x), round(y + low), shadow=False, z=2.2)
def haul(me, n, x1, yaw1, up=0.0, wide=12, how='both', tip=0.0, each=None):      # the set by its cable to another place, round behind him, and on its way it turns as far as it must
    tv = me.tv; f = me.f; a = tv.p[:]; old = tv.tilt if tv.mode == 'drag' else 0; tv.mode = 'free'; ax = (math.degrees(math.atan2(tv.n[0], tv.n[1])) + 180) % 360 - 180; turn = yaw1 * f - ax
    for i in range(n):
        q = EASE[how]((i + 1) / n); b = tv.p[:]; tv.p = [lerp(a[0], x1, q), lerp(a[1], me.y / D + 1.5, q) - wide * math.sin(q * math.pi), lerp(a[2], tv.h / 2, q) + up * math.sin(q * math.pi) ** .8]; tv.v = [p - o for p, o in zip(tv.p, b)]
        tv.a, tv.n = solid.stand(ax + turn * q); k = old * (1 - q) * f + tip * f * math.sin(q * math.pi); tv.a, tv.n = (solid.spin(e, (0, 1, 0), k) for e in (tv.a, tv.n)); tv.cable = max(LV[tv.L]['cable'], math.dist(tv.fist(), tv.plug()) + .5); each and each(i, q); yield
def settle(me):                                       # out of the swing to where he carries it: one way, round behind him, down
    o, tv, L = me.o, me.tv, me.level; o.on = False; f = me.f; tv.mode = 'free'; me.dir = 'right'; g = me.play(Key(CARRY[L], 14, 0, 'both'))
    for _ in haul(me, 14, me.x + (9 if L == 1 else -LV[L]['drag']) * f, 24 if L == 1 else 16, 2, 10): next(g, None); yield
    tv.v = [0.0] * 3; tv.mode = 'hang' if L == 1 else 'drag'; tv.tilt = 0; tv.lit = 1; tv.cable = LV[L]['cable']; L > 1 and me.c.thud(tv.p[0], me.y, .3 + .2 * L); me.count = 0; me.p = me.rest; me.calm = True
def setdown(me):                                      # he throws his back into it, it comes over the ground behind him and stands before him
    c, tv, L = me.c, me.tv, me.level; me.calm = False; tv.lit = 0; f = me.f; yield from me.play(Key(P(near=(3, -9), far=(1, -8), lean=.26, sink=2.6, feet=((-5, 0), (4, 0))), 6, 0, 'both')); n = 9 + L
    g = me.play(Key(P(near=(4, -15), far=(2, -13), lean=-.14, sink=1, feet=((-5, 0), (4, 0))), n // 2, 0, 'both'), Key(P(near=(10, -8), far=(8, -6), lean=.34, sink=3.2, head=(1, 1), feet=((-6, 0), (5, 0))), n - n // 2, 0, 'into'))
    for _ in haul(me, n, me.x + AT[L] * f, 24, 9 + 3 * L, 16, 'both', 12): next(g, None); yield
    x = tv.p[0]; tv.stood(x); c.thud(x, me.y - 5, .6 + .3 * L); c.burst('uwg', x, me.y + 3, 1, 4 + 3 * L, 1.8, lift=1.6, shape='chip', rest=26, glow=False); c.jolt = 3 + L; c.stop = 1 + (L > 1); [c.puff(x + e * tv.w * .55, me.y - 3, 1, 2 + .7 * L, 'uwn', 12, vx=1.1 * e, vu=.1, z=-2) for e in (-1, 1)]; knock(tv, 7); tv.m = 'white'
    yield; yield; tv.m = 'near' if L < 3 else 'who'; tv.lit = 1; yield from me.play(Key(HOLD[0], 8, 0, 'out'))
def tug(me, d):                                       # what it pulls at the set drags him along: the set scrapes on, his heels cut the grass
    tv = me.tv; f = me.f; tv.p[0] += d * f; me.x += d * f * .8; tv.rut += d
    if tv.rut > 1.4: rut(me.c, tv.p[0] - f * tv.w * .3, me.y + 1, 2, me.level); rut(me.c, me.x + 5 * f, me.y, 1.5, 1); tv.rut = 0
def outs(me, n, k):
    """how it hangs out at stage n; k its clawing, 0 to 1: the hand goes ahead, comes down, and it draws itself by it"""
    L = me.level; B = me.guest.base(); r = ((7,), (4, 21), (11, 27, 38))[L - 1][n - 1]
    ahead_ = lambda k: (EASE['both'](k / .3), 1) if k < .3 else (1, 1 - (k - .3) / .1) if k < .4 else (1 - EASE['both']((k - .4) / .6), 0); a, up = ahead_(k % 1); b, vp = ahead_((k + .5) % 1); go = (6 + 2 * L) * (.45 if n == 1 and L > 1 else 1)
    lift = lambda e: 3 + 5 * n if e else 0
    if n == 1: return Look(0, a=(r + go * a, min(B - 2, (6, 6, 9)[L - 1] + (0, 0, 0)[L - 1] + 1.5) - 4 * up * a), oa=.3 + .7 * up * a)
    if n == 2: return Look((0, 4, 4)[L - 1], 10, a=(r + go * a, B - 2 - lift(1) * up * math.sin(a * math.pi * .5)), b=((9, 6), (12, 9))[L - 2], oa=.4 + .6 * up, ob=.35)
    return Look(21 + 3 * math.sin(k * math.tau), 4, a=(r + go * a, B - 2 - 13 * up * a), b=(r - 13 + go * b, B - 4 - 11 * vp * b), oa=.4 + .6 * up, ob=.4 + .6 * vp, head=1.5 * math.sin(k * math.tau), jaw=.7)
def stages(me, n, per=26, last=12):                   # a stage a level; who comes into its reach is taken hold of and stands there, nobody is struck
    c, G, tv, L = me.c, me.guest, me.tv, me.level; f = me.f; me.grab = []; G.sway = .6; k = 0.0
    for e in range(n):
        tv.flash = 1; tv.m = 'snow'; knock(tv, 5 + 2 * e); c.jolt = max(c.jolt, 1 + e); slivers(c, G.at()[0], me.y + 2, 6 + 3 * L, 1); G.job = None; first = G.q if G.q.a else Look(0, a=(2, 1), oa=.1); keys.stage(e + 1); p0 = me.p; m = per + (last if e == n - 1 else 0)
        for i in range(m):
            q = min(1, (i + 1) / 9); k0 = k; k += 1 / 21; want = outs(me, e + 1, k); me.p = p0.mix(HOLD[e], EASE['out'](min(1, (i + 1) / 7))); me.p.lean -= .05 * math.sin(k * math.tau * (2 if e == 2 else 1))
            for w in c.foes:
                if len(me.grab) < (1, 1, 2)[L - 1] and w not in me.grab and not w.hidden and w.stunned <= 0 and i > 8 and abs(w.y - me.y - 2) < 9 and 0 < (w.x - G.at()[0]) * f < (want.a[0] if e else want.a[0] + 4) + w.w: me.grab.append(w); w.took = c.t; w.held_ = True; w.stunned = 8; c.jolt = 3; w.shake = 1; tv.flash = 1; c.burst('uwk', w.x - 5 * f, w.y, 4, 3, 1, lift=1, shape='chip', rest=12, glow=False)
            for j, w in enumerate(me.grab):           # its hand is shut on the near side of it, and jerks
                h = 1 if j else 0; g = min(1, (c.t - w.took + 1) / 3); w.stunned = 8; w.shake = c.t % 9 < 3; to = ((w.x - G.at()[0]) * f - w.w * .45, w.y - w.high * .7 - G.at()[1] + .8 * math.sin(c.t * 1.3)); now = want.a if not h else want.b; now = tuple(lerp(u, v, g) for u, v in zip(now, to))
                if h: want.b, want.ob = now, .25
                else: want.a, want.oa = now, .25
            G.q = first.mix(want, EASE['both'](q)); s_ = k % 1
            if s_ > .4: tug(me, .09 + .03 * e)
            if e and s_ >= .4 > k0 % 1 and not me.grab: x, _ = G.world(want.a); scrape(c, x + 3 * f, me.y + 2, L, 6 + 2 * L, f); c.jolt = max(c.jolt, 1 + e // 2)
            if e == 2 and (k + .5) % 1 >= .4 > (k0 + .5) % 1 and len(me.grab) < 2: x, _ = G.world(want.b); scrape(c, x + 3 * f, me.y + 1, L, 9, f)
            yield
class Runner:
    """it, out of the glass. kind 1 the pale one, 2 her with the hair, 3 the black one; lane: px beside the middle; s how far it has gone, x where it is; it strikes who it touches, once a way"""
    def __init__(s, me, kind, lane=0, hard=2, x=None): s.me, s.c, s.kind, s.lane, s.hard = me, me.c, kind, lane, hard; s.x0 = me.guest.at()[0]; s.f = me.f; s.x = s.x0 - 10 * s.f if x is None else x; s.y = me.y + 3; s.s = 0.0; s.air = 1.0; s.fall = 0; s.tear = 0; s.on = True; s.lean = .55; s.done = []; s.px = {}; s.clip = True; s.k = 0; s.high = me.guest.base(); s.last = []; s.grip = s.up_ = 0; s.c.each.append(s.draw); me.runs.append(s)
    def step(s, v):
        c, f = s.c, s.f; x0 = s.x; s.x += v * f; s.s += v; s.k += 1; S = 66 if s.kind == 3 else MAN[s.kind]['S']; s.touch()
        for at, ahead_, dy in (((0, 8, 1), (.5, 8, -3)) if s.kind < 3 else ((.5, 22, 0), (.88, -12, -4))):      # a foot comes down: a torn print, clods behind it
            if s.air < .4 and int(s.s / S - at) != int((s.s - v) / S - at): paw_(c, s.x + ahead_ * f, s.y + dy, f, s.kind); c.burst('uwg' if s.kind < 3 else 'gwn', s.x + ahead_ * f, s.y, 0, 2 + s.kind, 1.3, 180 if f > 0 else 0, 80, lift=1.4, shape='chip', rest=16, glow=False); c.jolt = max(c.jolt, 1 + (s.kind == 3))
    def front(s): return (5, 7, 19)[s.kind - 1]
    def touch(s):
        c, f = s.c, s.f
        for q in list(c.foes):
            if q.hidden or q.big or q in s.done or s.air > .8 or not -6 < (s.x + s.front() * f - q.x) * f + q.w * .5 < 26 or abs(q.y - s.y + 1) > (9, 11, 11)[s.kind - 1]: continue
            s.done.append(q); s.strike(q)
    def strike(s, q):
        c, f = s.c, s.f; side = 1 if q.y > s.y - 1 else -1; q.held_ = False; q.shake = 0; q.hits += s.hard - 1; up_ = s.me.level == 2 and f == s.me.f; q.hit((.5 if up_ else 1.1 + .3 * s.hard) * f, side * (0 if up_ else .5), up=3 if up_ else 1.7 + .35 * s.hard, spin=(8 + 3 * s.hard) * f, stun=26 + 6 * s.hard, size=.8 + .25 * s.hard); slivers(c, q.x - 4 * f, q.y, q.high, 1 + s.hard); c.stop = 1; c.jolt = max(c.jolt, 2 + s.hard)
        if q.hits >= (99 if q.big else 3): c.go(after(9, _smash(q, s.me.f)))
    def body(s, t):
        g = beast(s.s, t) if s.kind == 3 else man(s.kind, s.s, t, s.lean, s.air, s.fall, s.grip)
        if s.kind < 3: up = (s.high - 12.2 * MAN[s.kind]['k']) * s.air + s.up_; g = {(x, round(y - up)): v for (x, y), v in g.items()}
        g = lines(g, t, s.tear, s.kind * 3); X = round(s.x); lim = s.x0 - SCREEN[s.me.level] * s.me.f; return {(X + x * s.f, y): v for (x, y), v in g.items() if y <= 1 and (not s.clip or (X + x * s.f - lim) * s.me.f > 0)}
    def draw(s, sc, t):
        if not s.on: return
        s.px = g = s.body(t); X, Y = round(s.x), round(s.y); r = (9, 11, 25)[s.kind - 1]
        s.tear < .5 and sc.flat(Cell({(a, b): 'g' for a in range(-27, 28) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.6) ** 2 <= 1 and (not s.clip or (X + a - s.x0) * s.me.f > 0)}), X, Y)
        s.last.append((t, s.x)); del s.last[:-5]; v = abs(s.x - s.last[0][1])
        if v > 9 and s.tear < .4:                      # what it leaves in the air: a few of its lines, dark under light, torn from the far end
            h = {}; top = min((y for _, y in g), default=-20); seed = s.kind * 7
            for y in range(top + 3, -2, 4):
                edge = min((x * s.f for (x, b), _ in g.items() if b == y), default=None)
                if edge is None or noise2(y, t // 3, seed) < .3: continue
                l = v * (.4 + .7 * noise2(y, t // 2, seed + 1))
                for i in range(1, round(l)):
                    x = round((edge - i) * s.f)
                    if noise2(x // 3, y, seed) < i / l * .9 or s.clip and (x - s.x0) * s.me.f < 2: continue
                    h[x, y] = ('W' if i < l * .4 else 'g') if s.kind < 3 else ('g' if i < l * .4 else 'k'); h.setdefault((x, y + 1), 'k')
            h and sc.put(Cell({(x - X, y): v_ for (x, y), v_ in h.items()}, True), X, Y, shadow=False, z=.8)
        sc.put(Cell({(x - X, y): v_ for (x, y), v_ in g.items()}, True), X, Y, shadow=False, z=2.5)
def paw_(c, x, y, f, kind):                           # one print, torn: a heel, toes, the sods behind
    g = {(a * f, b): 'k' if math.hypot(a, b * 1.6) < 1.7 else 'w' for a in range(-3, 4) for b in range(-1, 2) if math.hypot(a, b * 1.6) < 2.2 + (kind == 3)}; g.update({(-4 * f, 1): 'g', (-5 * f, 0): 'w', (4 * f, -1): 'w'}); seed = round(x)
    fx(c, 40, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, seed) > (k - 24) / 16}), x, y))
def homeward(me, r, n=24):                            # what is left of it goes back: strips of it, low, over the grass, the nearest first, all into the glass
    c, G, f = me.c, me.guest, me.f; gx, gy = G.at(); H = GLASS[me.level][2]; seed = r.kind * 11; wide, high, m = ((13, 20, 15), (15, 25, 19), (24, 24, 26))[r.kind - 1]; far = abs(r.x - gx) + wide; r.on = False; me.home = c.t + n
    D_ = [(r.x + (noise2(i, 1, seed) * 2 - 1) * wide, r.y - 1 - high * i / m, 8 + 10 * noise2(i, 2, seed), noise2(i, 3, seed)) for i in range(m)]
    def d(k, sc):
        out = {}
        for x, y, l, z in D_:
            wait_ = 4 * abs(x - gx) / far + 7 * z; e = (k - wait_) / (n - 11)
            if e >= 1: continue
            e = max(0, e) ** 1.7; X = lerp(x, gx, e); Y = lerp(y, gy + (y - r.y + 14) * .02 * H, min(1, e * 1.1)) + 1.6 * math.sin(k * .8 + z * 9) * (1 - e); long = l * (.6 + 1.6 * math.sin(min(1, e * 1.2) * math.pi))
            for i in range(round(long)):
                u = X + i * f
                if (u - gx) * f < -2 or noise2(round(u) // 3, round(Y), k // 2) < i / long * .5: continue
                a = round(u) - round(gx), round(Y) - round(r.y); out[a] = 'W' if i < long * .45 else 'g'; out.setdefault((a[0], a[1] + 1), 'k')
        out and sc.put(Cell(out, True), gx, r.y, shadow=False, z=2.4)
    fx(c, n, d); c.go(after(n - 3, seen_(me)))
def seen_(me): me.tv.flash = me.level < 3; me.tv.m = 'white'; knock(me.tv, -5); me.c.jolt = max(me.c.jolt, 3); yield; yield; me.tv.m = 'snow'
def out_(r, v):                                       # head first out of the glass, down, and it runs
    n = 7
    if r.kind == 3: r.air = 0
    for i in range(n):
        q = (i + 1) / n; r.air = 0 if r.kind == 3 else 1 - EASE['into'](min(1, q * 1.05)); r.lane and setattr(r, 'y', r.y + r.lane / n * .5); r.step(v * (1.15 - .2 * q)); q == 1 and r.kind < 3 and r.c.thud(r.x + 6 * r.f, r.y, .4)
        yield
    r.y = r.me.y + 3 + r.lane * .5
def on_(r, far, v):
    while (r.x - r.x0) * r.me.f < far if r.f == r.me.f else (r.x - r.x0) * r.me.f > far:
        r.y += max(-1, min(1, r.me.y + 3 + r.lane - r.y)); b = next((q for q in r.c.foes if q.big and not q.hidden and q not in r.done and abs(q.x - r.x) < q.w * .5 + 12 and (q.x - r.x) * r.f > 0 and abs(q.y - r.y) < 14), None)
        if b: yield from cling(r, b)
        r.step(v * (.9 + .2 * abs(math.sin(r.s * .16)))); yield
def undone(r, v, n=9):                                # its legs go, it falls on along the ground and is only lines
    for i in range(n): q = (i + 1) / n; r.fall = EASE['both'](min(1, q * 1.4)); r.lean = lerp(.55, 1.5, q); r.tear = max(0, q - .35) * 1.25; r.step(v * (1 - .75 * q)) if r.kind < 3 else (setattr(r, 'x', r.x + v * (1 - .8 * q) * r.f), r.touch()); i == n // 2 and r.c.thud(r.x + 8 * r.f, r.y - 3, .6); yield
    homeward(r.me, r); yield
def go1(me): r = Runner(me, 1, 0, 2); yield from out_(r, FAST[1]); yield from on_(r, FAR[1], FAST[1]); yield from undone(r, FAST[1])
def go2(me):                                          # she stops in her own noise, turns, and comes back through all of them
    r = Runner(me, 2, 0, 2); v = FAST[2]; yield from out_(r, v); yield from on_(r, FAR[2], v)
    for i in range(5): r.tear = (.15, .3, .45, .4, .2)[i]; r.lean = (.3, 0, -.2, 0, .3)[i]; r.step((3.4, 2, .8, .5, 1)[i]); i == 2 and (setattr(r, 'f', -r.f), r.done.clear(), rut(me.c, r.x, r.y, 9, 2)); yield
    r.tear = 0; r.lean = .55; yield from on_(r, 24, v)
    for i in range(6): r.air = EASE['both']((i + 1) / 6); r.step(v * 1.1); yield
    r.on = False; yield from seen_(me)
def go3(me):                                          # the black one first, and after it who was in there before
    r = Runner(me, 3, 0, 3, me.guest.at()[0] + 12 * me.f); c = me.c; c.go(after(12, one_(me, 1, -16))); c.go(after(23, one_(me, 2, 12))); yield from out_(r, FAST[3]); yield from on_(r, FAR[3] - 20, FAST[3]); yield from undone(r, FAST[3])
def one_(me, kind, lane): me.c.go(dim(me.tv, 'white')); me.c.jolt = 3; r = Runner(me, kind, lane, 3); yield from out_(r, 5.8); yield from on_(r, FAR[3], 5.8); yield from undone(r, 5.8)
def cling(r, q):                                      # too big to throw: it hangs on it, beats on it, then goes into it as lines and comes out at its back
    c, f = r.c, r.f; r.done.append(q); q.held_ = True; first = f == r.me.f; x0 = r.x
    if first:
        q.hits += 1; q.flash = 2; c.jolt = 4; c.stop = 1; q.vx = 1.2 * f
        for i in range(17):
            r.grip = min(1, (i + 1) / 4); r.x = q.x - (q.w * .5 + 8) * f; r.s += 1.6; r.up_ = 3 * r.grip; q.stunned = 9; q.shake = i % 6 < 3; q.lean = .1 * f * math.sin(i * .8)
            if i in (6, 11, 16): q.flash = 2; q.hits += 1; c.jolt = 3; slivers(c, q.x - 6 * f, q.y, q.high * 1.5, 2)
            yield
    out = q.x + (q.w + 9) * f; n = 6 if first else 4; x0 = r.x
    for i in range(n): k = (i + 1) / n; r.tear = .62 * math.sin(k * math.pi) ** .6; r.grip = 1 - k; r.up_ = r.up_ * .6; r.s += 3; r.x = lerp(x0, out, k); i == n // 2 and stagger(q, f, r); yield
    r.tear = r.up_ = r.grip = 0; q.lean = q.shake = 0
def stagger(q, f, r):
    c = q.c; q.hits += 2; q.hit(1.6 * f, stun=60, size=2.4); q.held_ = True; c.stop = 2; c.jolt = 6; slivers(c, q.x + 9 * f, q.y, q.high * 1.4, 5)
    def sway():
        for i in range(26): q.lean = .34 * f * math.sin((i + 1) * .32) * (1 - i / 26); q.stunned = max(q.stunned, 20); yield
        q.lean = 0
    c.go(sway()); f != r.me.f and c.go(after(5, _smash(q, r.me.f)))
def letgo(me):                                        # the cable runs through his fist, he goes back a step as who pulls and is let go; it is out
    c, tv, G, L = me.c, me.tv, me.guest, me.level; keys.let('heavy'); G.job = None; G.q = Look() if L < 3 else G.q; tv.m = 'white'; tv.flash = 2; c.jolt = 4 + L; c.stop = 2; knock(tv, 9); slivers(c, G.at()[0], me.y + 2, G.base(), 2 + L); [setattr(w, 'stunned', 30) or setattr(w, 'shake', 0) for w in me.grab]
    c.go(me.play(Key(P(near=(3, -9), far=(0, -7), lean=-.46, sink=3.6, head=(-1, 0), feet=((-8, 0), (3, 0))), 4, -3, 'out'), Key(P(near=(6, -8), far=(3, -5), lean=.1, sink=1.4), 12, 0, 'both')))
    if L == 3: G.q = Look()
    tv.lit = 0; c.go(dim(tv)); yield from (go1, go2, go3)[L - 1](me)
    while any(r.on for r in me.runs) or c.t < me.home: yield
def dim(tv, m='white'): tv.m = m; yield from wait(3); tv.m = 'line'; yield from wait(3); tv.m = 'dark'
def takecable(me, x):                                 # home: he hauls it back round to where he carries it
    c, tv, L = me.c, me.tv, me.level; f = me.f; tv.m = 'snow'; tv.lit = 1; [setattr(q, 'way', (216, q.y)) or setattr(q, 'speed', 2.6) for q in c.foes]; yield from me.play(Key(P(near=(9, -9), far=(7, -7), lean=.2, sink=2), 6, 0, 'both')); x0 = me.x; n = 15; g = me.play(Key(P(near=(-1, -12), far=(-3, -9), lean=-.3, sink=3, feet=((-6, 0), (4, 0))), 6, 0, 'both'), Key(CARRY[L], n - 6, 0, 'both'))
    def back(i, q): me.x = lerp(x0, x, q)
    for _ in haul(me, n, x + (9 if L == 1 else -LV[L]['drag']) * f, 24 if L == 1 else 16, 3 + 2 * L, 14, each=back): next(g, None); yield
    me.x = x; tv.v = [0.0] * 3; tv.mode = 'hang' if L == 1 else 'drag'; tv.tilt = 0; tv.cable = LV[L]['cable']; tv.m = 'who'; L > 1 and c.thud(tv.p[0], me.y, .3 + .15 * L); me.p = me.rest = CARRY[L]; me.calm = True
def start(L, x=None, y=66): c, me, tv = begin(L, x or (40, 41, 43)[L - 1], y + 3 * (L == 3)); me.count = 0; me.way = -1; me.runs = []; me.home = 0; Orbit(me).hit = tellycable.blow(me); me.guest = Held(me); return c, me, me.x
def later(n, q, x, y, v): yield from wait(n); q.way = (x, y); q.speed = v
def held(L):
    c, me, X0 = start(L); X1 = X0 + AT[L] + 8; R = tellycable.OUT[L][0]; near_ = (18, 33, 38)[L - 1]
    y0 = me.y + 1; A = mob(c, 194, y0, (X0 + R + 9, y0), 3.6)
    def go():
        keys.say('light: a swing by its cable'); yield from me.stand(18); yield from light(me); A.way = (X1 + near_ + 12, y0 + 1); A.speed = 1.6; yield from settle(me); yield from me.stand(4)
        for i, (y, dx) in enumerate((((59, 41),), ((57, 50), (78, 66)), ((54, 52), (84, 58)))[L - 1]): c.go(after(16, later(0, mob(c, 194 + 16 * i, y, None), X1 + dx, y, 1.9)))
        keys.press('heavy', L); keys.say(('heavy held: a hand comes out', 'heavy held: a hand, then the arm', 'heavy held: a hand, an arm, the waist')[L - 1]); yield from setdown(me); c.go(later(26 * (L - 1) + 16 - 6 * (L > 1), A, X1 + near_, y0 + 1, 1.2)); yield from stages(me, L)
        keys.say(('let go: out, and through all of them', 'let go: through them, and back again', 'let go: it comes, and not alone')[L - 1]); yield from letgo(me); yield from wait(3); keys.say(); yield from takecable(me, X0); yield from me.stand(12)
    return ended(c, go(), 330)
def big(L):
    c, me, X0 = start(L); X1 = X0 + AT[L] + 8; A = mob(c, 200, 67, (X0 + 46, 67), 2.2, True)
    def go():
        keys.say('a big one: a swing only shakes it'); yield from me.stand(30); yield from light(me); A.way = (X1 + 50, 68); yield from settle(me); yield from me.stand(4)
        keys.press('heavy', L); keys.say('heavy held: the arm takes hold of it'); yield from setdown(me); c.go(later(32, A, X1 + 32, 68, 1.2)); yield from stages(me, L)
        keys.say('let go: she hangs on it, then goes through'); yield from letgo(me); yield from wait(3); keys.say(); yield from takecable(me, X0); yield from me.stand(12)
    return ended(c, go(), 330)
SCENES = dict(held=held, big=big); LEVELS = dict(big=(2,))
