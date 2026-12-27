# arm.py: the tied arm. one arm fights, the other is bound in the red cloth: an animal of its own that he holds back. here: the animal (its
# bones, hand, hide), the cloth round it (turns, the loose end as a rope), its smear and bursts, him with it (Bound). sheet: arm_shapes.py
from scene import *
TURNS = {1: 3, 2: 4, 3: 5}                          # how often the cloth goes round it: the count of a
BONES = {1: (7.5, 8.5), 2: (9.5, 12.5), 3: (13, 17)}  # upper arm, forearm: 1 a man's, 2 too big, 3 too long
RESTARM = {1: (3, -10), 2: (-14, -5), 3: (-19, -3)}  # bound: 1 in a sling across his chest, 2 hanging heavy behind, 3 its knuckles on the ground
FAT = {1: (3.2, 2.8, .4), 2: (3.6, 3, 1.4), 3: (3.4, 2.6, 1.3)}         # upper arm, wrist, how the forearm swells
PALM = {1: 2.4, 2: 3.5, 3: 4}; FINGER = {1: (2.6, 2.4, 0), 2: (4.4, 3.2, 1.8), 3: (5, 4, 4)}       # two joints and the claw
SMALL = {1: 1, 2: .7, 3: .8}                        # how far it is drawn in while all turns are on
HIDE = {1: 'ouwk', 2: 'nkkk', 3: 'pnkk'}; CLAW = {1: 'o', 2: 'oo', 3: 'Ws'}; TONE = {1: 'Wyb', 2: 'sor', 3: 'Wip'}
class Q(Pose):
    """a pose with the animal in it. arm: where its palm is (as the fists: he stands, before the roll); spread 0 to 1.4 how far the
    fingers stand apart, curl degrees they bend in, wrist degrees the hand is bent, bow the side of the elbow, hold: his other
    hand is on its wrist, plant: arm is a place on the stage, his roll does not move it, dig: from there on it is under the ground"""
    def __init__(s, *a, arm=(0, 0), spread=1, curl=40, wrist=0, bow=1, hold=False, plant=False, dig=False, **k): super().__init__(*a, **k); s.arm, s.spread, s.curl, s.wrist, s.bow, s.hold, s.plant, s.dig = arm, spread, curl, wrist, bow, hold, plant, dig; s.near = s.near or (0, -8)
    def but(s, **k): return Q(**{**s.__dict__, **k})
    def mix(s, o, k):
        b = Pose.mix(s, o, k); m = lambda n: lerp(getattr(s, n), getattr(o, n, getattr(s, n)), k); w = o if k >= .5 and hasattr(o, 'arm') else s; a = getattr(o, 'arm', s.arm)
        return Q(**b.__dict__, arm=(lerp(s.arm[0], a[0], k), lerp(s.arm[1], a[1], k)), spread=m('spread'), curl=m('curl'), wrist=m('wrist'), bow=w.bow, hold=w.hold, plant=w.plant, dig=w.dig)
def q(pose, arm, **k): d = {**pose.__dict__, **{n: k.pop(n) for n in list(k) if n in pose.__dict__}}; d.pop('arm', 0); return Q(**d, arm=arm, **k)
HANDS['low'] = ('.oo.\nsooo\nsoou\noouu\n.uu.', '.oo.\nsooo\nsoou\noouu\n.uu.')      # his free hand at rest: small, bare, lit, low: a brown ball held out was a mug
def rest(level): return Q(far=(14, -5), hands=('fist', 'low'), elbow=(1, -1), feet=((-7, 0), (5, 0)), arm=RESTARM[level], bow={1: 1, 2: 1, 3: 1}[level], spread=.7, curl=62)
def flesh(px, a, b, w0, w1, belly, fn, cap=.5):     # a limb with a belly, px for px; fn(along px, across -1 dark to 1 lit) -> letter
    L = math.dist(a, b) or .1; ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L; nx, ny = uy, -ux
    if nx * -.6 - ny < 0: nx, ny = -nx, -ny
    r = max(w0, w1) / 2 + belly + 2
    for x in range(math.floor(min(a[0], b[0]) - r), math.ceil(max(a[0], b[0]) + r) + 1):
        for y in range(math.floor(min(a[1], b[1]) - r), math.ceil(max(a[1], b[1]) + r) + 1):
            u = (x - a[0]) * ux + (y - a[1]) * uy; v = (x - a[0]) * nx + (y - a[1]) * ny; k = max(0, min(1, u / L)); h = (w0 + (w1 - w0) * k) / 2 + belly * math.sin(math.pi * k ** .62) ** 1.3
            if u < 0 or u > L: h = math.sqrt(max(0, h * h - (u if u < 0 else u - L) ** 2 / cap)) if cap else -1
            if abs(v) <= h and (c := fn(u, v / max(.5, h))): px[x, y] = c
    return px
def spike(px, at, ang, l, w, tones):                # a thorn: wide at its root, to a point, lit on its upper side
    a = math.radians(ang); return flesh(px, at, (at[0] + math.cos(a) * l, at[1] + math.sin(a) * l), w, .7, 0, lambda u, v: tones[0] if v > -.1 or u > l * .75 else tones[-1], cap=1)
def hide(level, seg):                               # its skin: 1 burnt, pitted | 2 black, one glowing crack | 3 ink and navy, violet only on the lit edge
    T = HIDE[level]
    def fn(u, v):
        n = soft(u * 1.5 + seg * 20, v * 4 + 9, level) - .5; t = v + n * .7
        if level == 1: return ('w' if v > 0 else 'k') if n > .2 else T[0] if t > .5 else T[1] if t > -.05 else T[2] if t > -.65 else T[3]
        if level == 2:                               # one hot crack runs down it in corners; else a black mass with a cold edge
            z = abs((u + seg * 2) % 6 - 3) / 3 * 1.1 - .6; return ('s' if (u + seg) % 6 < 1.2 else 'o') if seg == 1 and abs(v - z) < .24 and u < 9.5 else 'n' if v > .45 else 'k'
        return 'p' if v > .3 and (u + seg * 3) % 7 > 1 else 'n' if v > -.35 and (u * .8 + seg) % 5 > 1.1 else 'k'
    return fn
def wrap(d, v, tw, bare):                           # the cloth d px down the arm: flat matt bands, slanting, a dark gap between two, a sand px where a band's edge takes light
    e = (d + v * 1.5) % 4.4
    return 'k' if e < 1 else 'w' if v < -.3 else 's' if v > .35 and e > 3.3 else 'r'
def ribbon(chain, w=4, phase=0, fork=9, tones='rwe'):        # cloth along points: it turns over (narrow where it does), light side, dark side, torn end
    P_ = [chain[0]]
    for i, (a, b) in enumerate(zip(chain, chain[1:])):
        p0, p3 = chain[max(0, i - 1)], chain[min(len(chain) - 1, i + 2)]; n = max(1, round(math.dist(a, b) * 2))
        for j in range(1, n + 1): t = j / n; P_.append(tuple(.5 * (2 * a[z] + (b[z] - p0[z]) * t + (2 * p0[z] - 5 * a[z] + 4 * b[z] - p3[z]) * t * t + (3 * a[z] - p0[z] - 3 * b[z] + p3[z]) * t ** 3) for z in (0, 1)))
    px = {}; N = len(P_)
    if N < 3: return px
    fork = min(fork, N / 5)
    for i, (x, y) in enumerate(P_):                 # a flat band, lit above, dark below, a slanting crease now and then, where it turns over it is thin; the end in two rags
        a, b = P_[max(0, i - 2)], P_[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d
        if ny > 0: nx, ny = -nx, -ny
        left = (N - 1 - i) / 2; z = (i / 2 + phase * 3) % 17; h = w / 2 * min(1, .35 + abs(z - 13) * .28)
        for j in range(-round(w), round(w) + 1):
            v = j / 2
            if left < fork:                         # split: two rags of unlike length
                e = (fork - left) / fork
                if (j > 0 and left < fork * .4) or abs(v) < .3 + e * .6 or abs(v) > h - e * w * .16: continue
                v += (2.1 if v > 0 else -1.7) * e
            elif abs(v) > h: continue
            over = z > 13 or z < 3                  # past the turn its dark side shows, with an ink fold along it
            px[math.floor(x + nx * v + .5), math.floor(y + ny * v + .5)] = ('k' if abs(j / 2 - h * .1) < .3 and 14.5 < z else 'w') if over else 's' if j / 2 > h - .6 and int(i / 2) % 5 < 2 else 'w' if j / 2 < -h * .3 else 'r'
    left = set(px); best = set()                    # no crumb beside it: the biggest piece alone
    while left:
        heap_ = [left.pop()]; one = set(heap_)
        while heap_: x, y = heap_.pop(); near_ = {(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)} & left; left -= near_; one |= near_; heap_ += near_
        best = max(best, one, key=len)
    return {q_: px[q_] for q_ in best}
class Tie(Gear):
    """its state this frame: loose turns, tail the loose end's points (in his px), awake 0 to 1, torn straps (b)"""
    def __init__(s, level): s.level = level; s.loose = 0; s.tail = None; s.t = 0; s.torn = 0; s.size = SMALL[level]
    def under(s, m): m.beast(); return ribbon(s.tail, {1: 3.8, 2: 4.6, 3: 5.4}[s.level], s.t * .1) if s.tail and len(s.tail) > 1 else {}
    def on(s, m):                                   # b: his other hand holds it, high on the upper arm, across his own chest
        if not m.p.hold or m.p.view == 'up': return {}
        a, b = (m.S if m.S else m.B)[:2]; at = (lerp(a[0], b[0], .55), lerp(a[1], b[1], .55) + .5); sh = m.shoulder[1]; m.handat[1] = at; el = (sh[0] + 2.5, sh[1] + 4); px = {}; bone(px, sh, el, 3.6, 3.4, 'bnn'); o = ink(px); f = {}
        md = (lerp(el[0], at[0], .5), lerp(el[1], at[1], .5) + 1); bone(f, md, at, 2.6, 2.6, 'oou'); o.update(ink(f)); f = {}; bone(f, el, md, 3.4, 3.4, 'ybn'); o.update(ink(f)); o.update(ink(stamp('.oo.\nsoou\noouu\n.uw.', at, 180))); return o
def torn_at(k, n): return int(k * 9) in (4, 2, 6, 0, 8)[:n] or int(k * 9) in (5, 3)[:max(0, n - 3)]      # b: which turns are gone, k of the arm's length
class Beast(Man):
    S = None
    def beast(s):                                   # its joints: shoulder, elbow, palm, and the way the hand points
        if hasattr(s, 'B'): return s.B
        L = s.gear.level; U, F = (b * s.gear.size for b in BONES[L]); p = s.p; sh = s.shoulder[0]; sh = (sh[0] - (L > 1) * 1.5, sh[1] - (L > 1) * 1.5); w = p.arm if p.plant else s.tf((p.arm[0], p.arm[1] - p.sink)); h = reach(sh, w, U + F - .3); e = joint(sh, h, U, F, p.bow); s.B = (sh, e, h, math.degrees(math.atan2(h[1] - e[1], h[0] - e[0])) + p.wrist)
        if L == 1 and not s.gear.loose and not p.dig and not p.plant:       # 1, bound: the sling. elbow out behind him, the hand hidden on his chest, the knot at his nape
            t = lambda x, y: s.tf((x - (y + 5) * p.lean, y)); s.S = (t(-4, -10), t(-9, -5.5), t(4, -9)); s.B = (*s.S, 0)
        s.handat[0] = s.B[2]; return s.B
    def sling(s):
        a, e, h = s.S; s.cutat = h; o = {}; q_ = {}; bone(q_, a, e, 4, 3.6, 'ybn'); o.update(ink(q_)); n = s.tf((-8 + 8 * s.p.lean, -13)); q_ = {}; bone(q_, e, n, 2, 2, 'rw'); bone(q_, n, (n[0] - 4, n[1] - 1), 1.6, 1, 'rw'); bone(q_, n, (n[0] - 3, n[1] + 3), 1.6, 1, 'w'); o.update(ink(q_))
        o.update(ink(flesh({}, e, h, 4.6, 4, .3, lambda u, v: hide(1, 1)(u, v) if s.gear.torn and torn_at(u / 14, s.gear.torn) else wrap(u, v, 0, 'k')))); return o
    def limb(s, n):
        if n == 0 and s.gear.level > 1 and s.p.view != 'up':        # the strap that ties it to his trunk, under the arm
            a, b = s.shoulder[0], s.belt; q_ = {}; bone(q_, (a[0] + 1, a[1] - 1), (b[0] + 6, b[1] + .5), 2.6, 2.6, 'rrw'); o = ink(q_); o.update(s.arm_()); return o
        s.beast()
        return (s.sling() if s.S else s.arm_()) if n == 0 else {} if s.p.hold else super().limb(n)
    def arm_(s, n=0):
        if n: return {} if s.p.hold else super().limb(n)
        g = s.gear; L = g.level; sh, e, h, ang = s.beast(); N = TURNS[L]; m = g.loose; U, F = (b * g.size for b in BONES[L]); w0, w1, belly = FAT[L]; free = m / N; w0 += .8 * free * (L > 1); w1 += .8 * free * (L > 1); belly += .5 * free * (L > 1); out = {}; lay = lambda x: out.update(ink(x))
        whole = U + F; cut = whole * (1 - max(0, m - 1) / (N - 1)) if m else whole + 9         # the cloth reaches to here, px from the shoulder
        us = math.dist(sh, e) / U; out_ = -1 if (e[0] - sh[0]) * (h[1] - sh[1]) - (e[1] - sh[1]) * (h[0] - sh[0]) > 0 else 1
        tw = (whole / (N - 1)); up, fo = {}, {}
        def skin(seg, off):
            bare = hide(L, seg)
            def fn(u, v):
                d = u + off
                if g.torn and torn_at(d / whole, g.torn): return bare(u, v)
                if d < cut: return wrap(max(0, d), v, tw, 'w')
                return bare(u, v)
            return fn
        fatU = .5 if cut > U * .5 else 0; fatF = .4 if cut > U + F * .5 else 0
        ea = math.degrees(math.atan2(e[1] - (sh[1] + h[1]) / 2, e[0] - (sh[0] + h[0]) / 2))
        if L > 1: lay(spike({}, e, ea if L == 2 else ea + (180 - ea) * .5 if 90 < ea % 360 < 270 else ea, {2: 5.5, 3: 9}[L], {2: 3.4, 3: 4}[L], {2: 'nk', 3: 'pn'}[L]))           # the spur of the elbow
        if L == 3:                                   # a mane of thorns down the forearm's outer side
            fa = math.atan2(h[1] - e[1], h[0] - e[0]); side = -1 if math.sin(math.radians(ea) - fa) < 0 else 1
            for k, l in ((.3, 6), (.52, 5.5), (.74, 4.5)): lay(spike({}, (lerp(e[0], h[0], k), lerp(e[1], h[1], k)), math.degrees(fa) + side * 128, l + 2, 3, 'nk'))
        flesh(up, sh, e, w0 + fatU, w0 + fatU, 0, skin(0, 0)); lay(up); flesh(fo, e, h, w0 + .4 + fatF, w1 - .8 + fatF, belly, skin(1, U)); lay(fo)
        if s.p.dig: g_ = 1 if s.p.dig == 'deep' else h[1]; k_ = (g_ - e[1]) / ((h[1] - e[1]) or 1); x_ = lerp(e[0], h[0], k_); out = {q_: c for q_, c in out.items() if q_[1] <= g_ - (abs(q_[0] - x_) > 4)}
        else: s.paw(out, h, ang, L, bool(m))
        s.cutat = (lerp(sh[0], e[0], cut / U), lerp(sh[1], e[1], cut / U)) if cut < U else (lerp(e[0], h[0], min(1, (cut - U) / F)), lerp(e[1], h[1], min(1, (cut - U) / F)))
        cap = {}; flesh(cap, (sh[0], sh[1]), (lerp(sh[0], e[0], .25), lerp(sh[1], e[1], .25)), w0 + 1.4, w0 + 1.2, 0, lambda u, v: 'y' if v > .5 else 'b' if v > -.4 else 'n', cap=1); lay(cap)
        return out
    def paw(s, out, h, ang, L, bare):
        p = s.p; r = PALM[L]; a = math.radians(ang); at = lambda d, o: (h[0] + math.cos(a + math.radians(o)) * d, h[1] + math.sin(a + math.radians(o)) * d); f1, f2, cl = FINGER[L]; lay = lambda x: out.update(ink(x)); T = HIDE[L]; skin = hide(L, 2); flip = -1 if math.cos(a) < 0 else 1
        mid = at(r * .7, 0)
        if not bare:                                 # wrapped to a mitt; what is too long comes through
            if L == 3:
                for o in (-38, 0, 38): lay(spike({}, at(r + 1, o), ang + o * .7 + flip * 20, cl + 2.4, 2.4, CLAW[L] * 2))
            if L == 2: [out.update(spike({}, at(r + .6, o), ang + o * .8 + flip * 15, 3.4, 2, 'o')) for o in (-30, 22)]
            k = {}; R = r * .92
            for x in range(-7, 8):
                for y in range(-7, 8):
                    u = (x * math.cos(a) + y * math.sin(a)) / R; w = (-x * math.sin(a) + y * math.cos(a)) / R; v = (-x * .5 - y) / R
                    if abs(u / 1.15) ** 3 + abs(w) ** 3 <= 1: k[math.floor(mid[0] + x + .5), math.floor(mid[1] + y + .5)] = wrap(u * R + 9, v, 0, 'k')
            lay(k); return
        k = {}
        for x in range(-6, 7):
            for y in range(-6, 7):
                if math.hypot(x, y) <= r: v = (-x * .5 - y) / r; k[math.floor(mid[0] + x + .5), math.floor(mid[1] + y + .5)] = skin(x + 3, v)
        if L == 1 and p.curl > 35: p = p.but(spread=p.spread * .3, curl=max(p.curl, 110))
        F = [(-46, 1), (0, 1.15), (44, 1)] if L == 2 else [(-60, .9), (-21, 1.1), (17, 1.15), (54, 1)] if L == 3 else [(-50, .9), (-15, 1.1), (18, 1), (48, .8)]
        th = (118 * flip, .75); order = [(th[0], th[1])] + [(o * flip, l) for o, l in F]
        if L == 2: T = 'kkkk'; lay = out.update; skin = lambda u, v: 'n' if v > .45 else 'k'
        def finger(o, l):
            b = at(r * 1.35 if abs(o) < 90 else r * .4, o * .8 if abs(o) < 90 else o); t1 = ang + o * p.spread; w = 1 if o * flip > 0 else -1; t2 = t1 - (1 if o > 0 else -1) * p.curl; c1 = (b[0] + math.cos(math.radians(t1)) * f1 * l, b[1] + math.sin(math.radians(t1)) * f1 * l); c2 = (c1[0] + math.cos(math.radians(t2)) * f2 * l, c1[1] + math.sin(math.radians(t2)) * f2 * l); g = {}
            wd = {1: 1.7, 2: 2.5, 3: 2.3}[L]; tone = lambda u, v: T[0] if v > (.2 if L != 2 else .3) else T[1]; flesh(g, b, c1, wd, wd, 0, tone); flesh(g, c1, c2, wd, wd * .8, 0, tone); lay(g)
            if cl: (out.update if L == 2 else lay)(spike({}, c2 if L != 2 else (lerp(c1[0], c2[0], .7), lerp(c1[1], c2[1], .7)), t2 - (1 if o > 0 else -1) * p.curl * .3, cl + 1, 2, CLAW[L]))
        finger(*order[0]); [finger(*o) for o in order[1:]]; lay(k)
class Bound(Him):
    """him with it: loose the count, tail its rope; b: hold"""
    def __init__(s, c, x, y, level, body=None):
        super().__init__(c, x, y, level, Tie(level), body, 'Wyb'); s.rest = rest(level); s.p = s.rest; s.loose = 0; s.rope = []; s.gust = (0, 0); s.rip = 0; s.way = []; s.size = SMALL[level]; s.lash = None; s.torn = 0; s.rags = True; s.long = 1
    def man(s): s.gear.loose, s.gear.t = s.loose, s.c.t; s.gear.size = s.size * s.long; s.gear.torn = s.torn; return Beast(s.look, s.live(), s.gear, s.chains if not s.calm else None)
    def draw(s, sc): s.white = s.flash > 0; f = s.flash; s.flash = 0; super().draw(sc); s.flash = f
    def cell(s):                                    # struck: his body alone turns white, the animal and its cloth keep their colours
        q = super().cell()
        if not s.white: return q
        m = s._m; own = set((m.sling() if m.S else m.arm_())) | set(ribbon(s.gear.tail, 5, s.c.t * .1) if s.gear.tail and len(s.gear.tail) > 1 else ()); return Cell({(x, y): v if v == 'k' or (x * s.f, y) in own else 'W' for (x, y), v in q.px.items()}, True)
    def live(s):
        p = super().live(); t = s.c.t; wild = s.loose / TURNS[s.level]
        if s.calm: k = min(1.3, s.size / SMALL[s.level]); p = p.but(curl=p.curl + 14 * math.sin(t * .21), arm=(-4 + (p.arm[0] + 4) * k, min(-2, -10 + (p.arm[1] + 10) * k) - (t % 46 in (3, 4, 7, 8)) - (wild > .4 and t % 5 < 2))) if s.level > 1 else p
        elif not s.smear and 0 < abs(s.vx) < 3 and hasattr(p, 'arm'): w = math.sin(t * (.37 if abs(s.vx) < 2 else .5)) * 2; p = p.but(arm=(p.arm[0] + w * (s.level > 1), p.arm[1] - abs(w) * .4 * (s.level > 1)), far=(p.far[0] - w * 1.4, p.far[1]) if p.far else None)
        return p
    def tick(s):
        s.size += (lerp(SMALL[s.level], 1, min(1, max(s.loose, s.torn * .8) / TURNS[s.level])) - s.size) * .4; super().tick(); s.gear.tail = None; m = s.man(); h = m.B[2]; X = lambda p: (s.x + s.f * p[0], s.lift - p[1]); s.trail[-1]['n'] = X(h); s.way.append((X(h), X(m.B[1]), s.rip)); s.way = s.way[-7:]
        a = X(m.cutat); n = round(s.loose * 2.6 + (s.loose > 0)) if s.rags else 0; seg = 3.6
        while len(s.rope) < n: q_ = s.rope[-1] if s.rope else [*a, *a]; s.rope.append([q_[0] - s.f * 1.5, q_[1], q_[0] - s.f * 1.5, q_[1]])
        del s.rope[n:]
        for i, r in enumerate(s.rope):               # it falls, drags in the air, whips behind what it hangs on
            vx, vu = (r[0] - r[2]) * .86, (r[1] - r[3]) * .86; r[2], r[3] = r[0], r[1]; r[0] += vx + s.f * s.gust[0] - s.f * .42 + .1 * math.sin(s.c.t * .23 - i * .8); r[1] += vu + .03 - .012 * i + .15 * math.sin(s.c.t * .24 - i * .75) + s.gust[1]
        for _ in range(6):
            px_ = a
            for r in s.rope: d = math.dist(px_, r[:2]) or .1; k = seg / d if d > seg else 1; r[0], r[1] = px_[0] + (r[0] - px_[0]) * k, max(px_[1] + (r[1] - px_[1]) * k, 0); px_ = r[:2]
        s.gear.tail = [((q_[0] - s.x) * s.f, s.lift - q_[1]) for q_ in [a] + s.rope] if n else None
        if s.lash: s.gear.tail = s.lash(((a[0] - s.x) * s.f, s.lift - a[1])); s.way[-1] = (X(s.gear.tail[-1]), 0, s.rip); s.rope = [[*X(q_), *X(q_)] for q_ in s.gear.tail[1:]]
    def swept(s, keep=4):
        px = super().swept(keep); W = s.way[-4:]
        if not any(w[2] for w in W[-2:]): return px
        return {**px, **rake(W, s.level, s.c.t)}
def rake(W, L, t):                                  # its smear: one torn sheet, white at the claws, dark behind; gaps between the fingers open it to the grass from the tail
    P_ = [w[0] for w in W]; S = []; px = {}
    for j in range(len(P_) - 1):
        if not W[j + 1][2]: continue
        n = max(2, int(math.dist(P_[j], P_[j + 1]) * 1.6)); S += [(lerp(P_[j][0], P_[j + 1][0], (i + 1) / n), lerp(P_[j][1], P_[j + 1][1], (i + 1) / n)) for i in range(n)]
    N = len(S); R = {1: 3, 2: 4.6, 3: 6}[L]; T = TONE[L]; K = {1: 2, 2: 3, 3: 4}[L]
    for i in range(N):
        a, b = S[max(0, i - 3)], S[min(N - 1, i + 3)]; d = math.dist(a, b) or 1; nx, nu = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; k = (i + 1) / N
        for j in range(-round(R * 2), round(R * 2) + 1):
            v = j / 2 / R; f = (v + 1) / 2 * K; n = min(K - 1, int(f)); c = abs(f - n - .5) * 2; start = (.05, .42, .16, .5)[(n + L) % 4]; wide = 1.02 - max(0, k - .84) / .16 * .75 if k > .72 else ((k - start) / (.72 - start)) ** .5 * .8 if k > start else -1
            if c > wide or (k > .9 and soft(S[i][0] * 2, j, 3) > .75): continue
            px[round(S[i][0] + nx * j / 2), round(-(S[i][1] + nu * j / 2))] = T[0] if k > .8 - .12 * v else T[1] if k > .45 - .1 * v else T[2]
    return px
def wedge(px, ang, r0, r1, w, bend, T, gone=0, seed=0):      # one solid torn wedge from r0 to its point r1: ragged on one side, light at its root, eaten from the root
    n = round((r1 - r0) * 2)
    for i in range(n):
        e = i / n
        if e < gone: continue
        a = math.radians(ang + bend * e * e); D = r0 + i / 2; h = w / 2 * (1 - e) ** .75 * min(1, .55 + e * 3) * (1 - gone * .5); notch = 1.3 if (i + seed * 3) % 9 > 5 and e > .15 else 0
        for j in range(-round(h * 2), round(h * 2 - notch) + 1): px[round(math.cos(a) * D - math.sin(a) * j / 2), round(math.sin(a) * D + math.cos(a) * j / 2)] = T[0] if e < .22 and gone == 0 else T[1] if e < .55 - j * .04 and gone < .3 else T[2]
def rend(c, x, y, up, ang, L, size=1.0, n=7, front=False):       # where it lands: solid torn wedges out of the far side of what it struck, behind it. 1 soot and ash, short | 2 broken embers | 3 a crest of thorns
    t0 = c.t; r = random.Random(c.t + round(x)); O = {1: (-58, -8, 40, 84), 2: (-74, -34, 4, 38, 78), 3: (-80, -46, -14, 16, 46, 80)}[L]; S = [(o + r.uniform(-7, 7), (r.uniform(.6, .8), r.uniform(.95, 1.2))[(i + L) % 2], r.uniform(-9, 9), r.randrange(9)) for i, o in enumerate(O)]; T = {1: 'Wyb', 2: 'sor', 3: 'ipn'}[L]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; grow = (.6, 1, 1.1, 1.15, 1.2, 1.24, 1.27)[min(6, k)]; gone = (0, 0, 0, .25, .45, .65, .82)[min(6, k)]; D = {1: 15, 2: 20, 3: 24}[L] * size
        for o, l, b, q_ in S: g = {}; wedge(g, ang + o, (3 if k < 2 else 6) * size, D * l * grow, {1: 5.5, 2: 6.5, 3: 6.5}[L] * size, b, T if k < 4 else T[1] + T[2] * 2, gone, q_); px.update(ink(g) if k < n - 1 else g)
        if px: sc.put(Cell(px, True), x, y + (3 if front else -1), lift=up + (3 if front else -1), shadow=False, z=6 if front else -2)
    c.each.append(d)
    if L == 1: c.burst('ybn', x, y, up, 9, 1.9, ang, 150, g=.05, life=26, lift=.7, shape='chip', drag=.94, glow=False)
    if L == 2: c.burst('ember', x, y, up, 9, 2.6, ang, 130, lift=1.4, life=22)
    if L == 3: c.burst('ippn', x, y, up, 8, 2.8, ang, 110, lift=1.2, life=22, shape='quill')
def breath(c, me, L):                               # what comes off it while it is bare: 1 soot sinks | 2 sparks rise from the cracks | 3 violet hair of smoke stands off it
    m = me.man(); a, b = m.B[1], m.B[2]; k = random.random(); x, u = me.x + me.f * lerp(a[0], b[0], k), me.lift - lerp(a[1], b[1], k)
    if L == 1: c.bit(x, me.y, u, random.uniform(-.3, .3), 0, -.1, .02, 24, 'ybn', shape='flake', glow=False)
    elif L == 2: c.rise_('Wsoorw', x, me.y, u, 1, 1, .8, 20, shape='dot')
    else: c.puff(x, me.y, u + 1, 3.2, 'pnnk', 13, vu=.55, vx=-me.f * .5, z=.4)
def shred(seed=0, w=3.4):                           # a length of the cloth on the ground, folded over itself twice, its end torn
    px = {}
    for a, b in (((-11, -2), (7, -3)), ((7, -3), (-4, 1)), ((-4, 1), (12, 2))): g = {}; bone(g, a, b, w, w, 'rrw'); px.update(ink(g))
    for q_ in ((12, 2), (13, 3), (12, 3), (13, 1), (-12, -1), (-11, -2), (-12, -3)): px.pop(q_, 0)
    return px
class Risen(Beast):
    """the animal without him: it stands out of the ground at (0, 0), up px high, bent toward lean"""
    def __init__(s, L, up, lean=0, spread=1.2, curl=30, ang=None):
        s.gear = Tie(L); s.p = Q(spread=spread, curl=curl); s.px = out = {}; F = BONES[L][1]; w1 = FAT[L][1]; h = (lean, -up + PALM[L]); foot = (-lean * .3, max(4, F - up)); lay = lambda x: out.update(ink(x)); fa = math.atan2(h[1] - foot[1], h[0] - foot[0])
        if L == 3: [lay(spike({}, (lerp(foot[0], h[0], k), lerp(foot[1], h[1], k)), math.degrees(fa) + 140 * w, 7, 3.4, 'nk')) for k, w in ((.25, -1), (.45, 1), (.6, -1), (.78, 1))]
        lay(flesh({}, foot, h, w1 + 2.4, w1 + .4, .6, hide(L, 1))); s.paw(out, h, math.degrees(fa) if ang is None else ang, L, True); s.px = {q_: c for q_, c in out.items() if q_[1] <= 1 + (abs(q_[0]) < 3)}
def hole(w=9, seed=0):                              # torn open turf seen from above: dark floor, its wall on the north side, a flat rim of clods
    r = random.Random(seed); px = {}; edge = [r.uniform(.75, 1.2) for _ in range(12)]
    for x in range(-w - 4, w + 5):
        for y in range(-6, 7):
            a = (math.atan2(y * 2.2, x) / math.tau * 12) % 12; k = math.hypot(x, y * 2.2) / w / lerp(edge[int(a)], edge[(int(a) + 1) % 12], a % 1)
            if k < .78: px[x, y] = 'w' if y < -1.2 and k > .45 else 'k'
            elif k < 1.12: px[x, y] = 'u' if (x * 7 + y * 3 + seed) % 5 < 3 else 'w'
            elif k < 1.3 and (x + y * 2 + seed) % 3: px[x, y] = 'g'
    return px
def furrow(n, L, seed=0, old=False):                # the turf it lifts on its way: broken slabs of unlike size, tufts on their lips, gaps between; old: what stays, a torn line of clods. 2 glows under them, 3 thorns
    r = random.Random(seed); px = {}; x = 0
    while x < n - 2:
        k = x / max(20, n); w = r.randint(3, 8); y0 = r.choice((-1, 0, 0, 1)); h = r.choice((1, 1, 2)) if old else round(2 + 4 * k + r.uniform(0, 2.4)); s_ = r.choice((-1, 1, 1)); g = {}
        for i in range(-1, w + 1): px[x + i, y0 + 1] = 'k' if L != 2 or old or i % 3 == 0 else 'o'; px.setdefault((x + i, y0), 'w')
        for j in range(h):
            for i in range(max(1, w - (j > h - 2) * 2)): g[x + i + j * s_ // 2, y0 - j] = 'l' if j == h - 1 and h > 1 else 'g' if j == h - 2 and i % 3 else 'u' if i < w * .6 else 'w'
        if not old or r.random() < .5: g.update({(x + r.randint(0, w - 1) + (h // 2) * s_, y0 - h - q_): 'g' for q_ in (0, 1)})
        px.update(g if old else ink(g)); x += w + r.choice((-1, 0, 2, 3) if old else (-1, -1, 0))
        if L == 3 and not old and r.random() < .7: px.update(ink(spike({}, (x, -1), -62 - r.random() * 40, 6 + 8 * k * r.uniform(.6, 1.1), 3, 'pn')))
    return px
def shedding(L, k, n):                              # what the arm throws off when it is stopped: thorns of its hide, one a loose turn, the outer ones fall first
    px = {}; S = {1: .8, 2: 1, 3: 1.25}[L]; T = {1: ('y', 'n', 'W'), 2: ('o', 'k', 's'), 3: ('i', 'p', 'W')}[L]
    for m in sorted(range(n), key=lambda m: -abs(m - (n - 1) / 2)):
        j = m - (n - 1) / 2; f = 1 - abs(j) / n * .5; gone = max(0, k - f * .75) / .22
        if gone >= 1: continue
        x, y = -abs(j) * 5.5 * S + (m % 2) * 2, j * (4.6 + k * 1.6) * S + gone * 4; a = math.radians(j * 7 + (m % 2) * 3); u, v = math.cos(a), math.sin(a); l = (9 + 2 * (m % 2)) * S; g = {}
        bk = (x - u * l * .8 * (1 - gone), y - v * l * .8 * (1 - gone)); tip = (x + u * l, y + v * l)
        flesh(g, bk, (x, y), .8, 3.3 * S, 0, lambda q_, c: T[1], cap=0); flesh(g, (x, y), tip, 3.3 * S, .6, 0, lambda q_, c: T[2] if q_ > l * .6 else T[0] if c > -.2 else T[1], cap=0); px.update(ink(g))
    return px

import arm_a, arm_b
def look(level):                                    # stands with it, walks, runs, slips, stands; at 3 it pulls at him once while he stands
    c = Stage(); me = Bound(c, 44, 66, level)
    def go():
        keys.say({1: 'a burnt arm in a sling', 2: 'the bound arm twitches', 3: 'it hangs to the ground and drags'}[level]); yield from me.stand(22); keys.stick(1); yield from me.go(26, pose=arm_a.WALK[level]); yield from me.go(44, 2.4, run=True, pose=arm_a.RUN[level]); keys.stick(-1); yield from me.dash(-40); keys.stick(); yield from me.settle(5); yield from me.stand(2)
        if level > 1: yield from arm_a.tug(me)
        yield from me.stand(18)
    return c.film(go(), n={1: 98, 2: 120, 3: 120}[level])
import legs; legs.grow(Bound)
SCENES = dict(look=look, **arm_a.SCENES, **arm_b.SCENES); LEVELS = {n: v for n, v in dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,)).items() if n in SCENES}
