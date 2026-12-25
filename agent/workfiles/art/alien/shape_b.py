# shape_b.py: It Learns, three ideas each for headless, hellhound and imp (scratch/alien/brief9.txt); python3 build.py shape_b <mob>_<idea>
import functools, math, random
import moves, mob, shard, metal_scale as ms, scale, body_scale
from scene import *
from scene import stage
from shard import P, Key, G, hx, need, short, struck_in, out_, bite, first, near_to, reach_, blow, prof, shp, sod, scar, splash
keys = shard.keys; poly, build, calm, fish, plates = ms.poly, ms.build, ms.calm, ms.fish, ms.plates
# ---- drawn heads. the dead man's: long hair, a pale face with two holes; the hound's: no ears, a blunt box full of teeth
def grid(s): return s.strip('\n').split('\n')
HEAD = grid("""
....kkkkkk.....
..kkybybbykk...
.kybynbnbbyyk..
.kbnbnnbyWWWk..
kybnnnbyWWWWWk.
kbnbnnbWkkWkkk.
kynbnbyWkkWkkk.
knbnnbbyWWWkWk.
kybnnbnyWWWWWk.
kbnbnbnkWkWkk..
knnbnnbkkrrrk..
kbnkbnbnkWkWk..
.kbknbknyWWk...
.kk.kbkkkkk....
.....k.........""")
DOG = grid("""
..k....k..........
.kyk..kyk.........
.kbykkkbyk........
.kbnbbynbbkkk.....
kybnbyyybkbyykkk..
kbnnnnkssknbbyyyk.
knbnnnnkknnnnnnbyk
kbnnnnnnnnbnnnnkkk
kybnnwkWkWkkWkWk..
kbnnwrrkrrkrrkk...
.kbnnrrrrrrrk.....
.kybnnkWkkWkWkWk..
..kbnnnnnnnbnnbk..
...kkbbnnbbbbkk...
.....kkkkkkkk.....""")
PUP = grid("""
.k..k........
kykkyk.......
kbybbykkkk...
kbnkssbyyykk.
knnnknnnnnbyk
kbnwkWkkWkWk.
.knwrrrrrrk..
.kbnkWkWkWkk.
..knnbbnnbk..
...kkkkkkk...""")
def scaled(g, at, fl=1, t=0, hot=False, big=0):      # a hound's head: its planes are rows of his scales, the light runs through them; eyes and teeth stay
    out = face(g, at, fl, 0, hot); run = t * .8 % 46; M = {}
    for (x, y), v in out.items():
        if v in 'nby' and not hot:
            q = (x - at[0]) * fl + (y - at[1]) * .5 + 14; r = q // 4; d = run // 4 - 1 - r
            if q % 4 < 1 and v != 'y': v = {'b': 'n', 'n': 'k'}[v] if (y - round(at[1])) % 3 else v
            elif d == 0: v = {'n': 'b', 'b': 'y', 'y': 'W'}[v]
            elif d == 1 and v == 'b': v = 'g'
        M[x, y] = v
    return M
def studded(c0, u, v, w):                            # the hound's collar: a dark band, its spikes out on both sides
    px = {}
    for i in range(-2, 3):
        for j in range(-round(w * 2), round(w * 2) + 1): z = j / 2; px[round(c0[0] + u * i * .6 - v * z), round(c0[1] + v * i * .6 + u * z)] = 'w' if abs(i) < 2 else 'u'
    for s in (-1, 1):
        for j in range(8): z = w + j / 2; k = j < 4; px[round(c0[0] - s * v * z), round(c0[1] + s * u * z)] = 's' if j < 5 else 'W'; k and px.setdefault((round(c0[0] - s * v * z + u), round(c0[1] + s * u * z + v)), 's')
    for z in (-w * .5, w * .5): px[round(c0[0] - v * z), round(c0[1] + u * z)] = 's'
    return ink(px)
def face(g, at, fl=1, quarter=0, hot=False):         # a drawn head laid at a px by its middle; quarter turns, as the game turns a thrown one
    h, w = len(g), len(g[0]); out = {}
    for y, r in enumerate(g):
        for x, c in enumerate(r):
            if c == '.': continue
            a, b = x - w // 2, y - h // 2
            for _ in range(quarter % 4): a, b = -b, a
            out[round(at[0]) + fl * a, round(at[1]) + b] = {'n': 'b', 'b': 'y', 'y': 'W'}.get(c, c) if hot else c
    return out
def rope(pts, w0, w1, t, spikes=0, hot=False):       # a neck, a braid, a tail: rows of plates along a way, thorns on its upper side
    W = curve(pts); n = len(W); M = {}; th = {}
    for i, (x, y) in enumerate(W):
        w = lerp(w0, w1, i / max(1, n - 1)); r = math.ceil(w)
        for a in range(-r, r + 1):
            for b in range(-r, r + 1):
                if a * a + b * b <= w * w + .3: M.setdefault((round(x) + a, round(y) + b), i * .5)
        if spikes and i % 14 == 7 and i < n - 6:
            a, b = W[max(0, i - 2)], W[min(n - 1, i + 2)]; d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; s = 1 if u >= 0 else -1
            for j in range(round((w + spikes) * 2)): k = j / 2; q = (round(x + v * s * k - u * k * .5), round(y - u * s * k - v * k * .5)); th[q] = 'y' if k > w + spikes * .5 else 'b'; th.setdefault((q[0] + (1 if u > 0 else -1), q[1]), 'b') if k < w + spikes * .6 else None
    return ink({**th, **plates(M, t, hot)})
def flames(n=9, r=6.0, t=0, seed=0, way=0, tail=0):  # a ball of fire that turns; its tail away from where it goes
    px = {}; R = math.ceil(r + tail) + 2; u, v = math.cos(way), math.sin(way)
    for a in range(-R, R + 1):
        for b in range(-R, R + 1):
            p, q = a * u + b * v, -a * v + b * u; l = r + (tail if p < 0 else 0); d = math.hypot(p / l, q / (r * (1 + min(0, p) / (l * 1.6)))) + (soft(a * .9 + t * 1.9 * u, b * .9 + t * 1.9 * v + t * .8, seed + 3) - .45) * .55
            if d < 1: px[a, b] = 'W' if d < .34 else 's' if d < .58 else 'o' if d < .82 else 'r'
    return ink(px)
class Loose:
    """a thing of its own beside him: x, y on the ground, up its height; fn(it, t) its px"""
    def __init__(s, c, fn, x, y, up=0, z=2, shade=True): s.c, s.fn, s.x, s.y, s.up, s.z, s.shade, s.on, s.t0, s.way = c, fn, x, y, up, z, shade, True, c.t, []; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.way.append((s.x, s.y, s.up)); del s.way[:-9]
        if s.shade: r = max(3, 8 - s.up * .15); sc.flat(Cell({(a, b): 'g' for a in range(-8, 9) for b in range(-2, 3) if (a / r) ** 2 + (b / 2.4) ** 2 <= 1}, True), s.x, s.y)
        sc.put(Cell(s.fn(s, t), True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def wake(it, px, n=8, l=5.4, t=0):                   # its scales are still on the way behind it
    for i, (x, y, u) in enumerate(it.way[-n:-1]):
        k = (len(it.way) - i) / n
        if k > 1.1: continue
        for j in ((-1, 1)[i % 2],): fish(px, x - it.x - j, (y - it.y) - (u - it.up) + j * (2 + 5 * k * noise2(i + it.c.t, j, 3)), 180 if it.x < x else 0, l * (1.15 - k * .6), i + t * .5, 1.5 - .6 * k)
    return px
def palm(me): h = me.hand(); return me.x + me.f * h[0], me.y, -h[1] + me.lift
def burnt(f, n=1): f.burn = min(3, f.burn + n)
def by(c, x, y, r=12, dy=9, but=()): return [f for f in near(c, x, y, r, dy) if f not in but and not f.flee]
def embers(c, x, y, up, n=5): c.burst('ember', x, y, up, n, 2.2, lift=1.6, life=15)
# ---- headless a: the head, swung by its hair. thrown, it bites its way out along the stick, and home to wherever he has gone
GAPE = HEAD[:10] + grid("""
knnbnbnkkkkkk..
kbnkbnbnkrrrk..
.kbknbkkrrrrk..
.kk.kbknkWkWk..
....kknyWWyk...
......kkkkk....""")
def low(me, m, hit, go, a0=146, a1=4, n0=8, n2=4, dip=.55, on_=None):      # swung from behind, low past his legs: nothing goes over his brow
    pre = P(sink=4, lean=-.2, near=(2, -12), head=(-2, 1), hang=G(-20)); m.to(m.name, 4, dip); yield from me.play(Key(pre, n0, -3, 'both', ang=a0)); m.to(m.name, 4, 1.0); D = hx(hit) - hx(pre) + go + 3; N = need(D, 3); x = me.x
    for i, t in enumerate(struck_in(D, N)): u = t if short(D, N) else max(0, (i + 4 - N) / 3) ** 1.4; me.p = pre.mix(hit, t); me.ang = lerp(a0, a1, u); me.smearing = u > 0; me.x = x + me.f * (go + 3) * t; yield
    me.smearing = False; on_() if on_ else None; yield from me.play(Key(hit, n2, 1, ang=a1 - 6))
def f_head(m, at, ang, k, t, hot):
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); L = 19 * k; e = (at[0] + u * L, at[1] + v * L + 2); o = rope([at, (at[0] + u * L * .5 - v * 1.5, at[1] + v * L * .5 + 2.5), e], 1.8, 2.6, t)
    g = 1 if u > -.1 else -1; H = (e[0] + u * 5, e[1] + v * 5); o.update(hair(H, g, t, 4 * hot)); o.update(face(HEAD, H, g)); return o
def hair(H, g, t, back=0):                           # long strands, out behind it and down
    o = {}
    for i, (x, y, l) in enumerate(((-6, 4, 9), (-3, 6, 11), (-7, 0, 7))): b = 1.6 * math.sin(t * .3 + i * 2) - back; o.update(rope([(H[0] + g * x, H[1] + y), (H[0] + g * (x - 2 + b * .5), H[1] + y + l * .5), (H[0] + g * (x - 5 + b), H[1] + y + l * (.9 if back < 2 else .4))], 1.5, .5, t + i * 9))
    return o
def headless_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy: keys.tap('light') if key else None; yield from low(me, m, out_((20, -14), 0, 34), near_to(me, c, m, 0), on_=lambda: [bite(c, f, me.f * 2.6, .8, .9, dmg=2) for f in reach_(c, m, 14)[:1]]); yield from me.play(Key(me.rest, 6, how='both', ang=me.restang)); return
    keys.tap('heavy') if key else None; yield from low(me, m, out_((21, -14), 0, 34), 6, n0=9, n2=1); m.hide = True; x0, y0, u0 = palm(me); x0 += 14 * me.f; st = dict(q=0, bit=0, out=1, gape=0)
    def look(it, t): px = ink(wake(it, {}, 4, 4.4, t)); g = 1 if st['out'] else -1; px.update(hair((0, 0), g, t, 5)); px.update(face(GAPE if st['gape'] else HEAD, (0, 0), g, st['q'], st['bit'] > 0)); return px
    it = Loose(c, look, x0, y0 + 1, u0); got = []; x1 = min(150, x0 + 78 * S_)
    def meet(way):
        for f in by(c, it.x, it.y, 13, 10, got): got.append(f); st['bit'] = 3; bite(c, f, way * 2.6, .8, .42, dmg=2, jolt=3, stun=70)
        st['bit'] -= 1
    c.go(me.play(Key(P(sink=2, lean=.05, near=(15, -14)), 8, -2, 'both', ang=-20)))
    for i in range(14): e = EASE['out']((i + 1) / 14); it.x = lerp(x0, x1, .55 * e + .45 * (i + 1) / 14); it.up = u0 - 3 * e; st['q'] = i // 2; meet(1); yield
    keys.stick(0, 1); c.go(me.go(0, 21, speed=2.6, turn=False)); st['q'] = 0; scar(c, it.x, it.y, 8, -1, 26)
    for i in range(9): st['gape'] = i > 1; st['out'] = i < 4; it.x += (2, 1, .5, 0, 0, 0, 0, 1, 1)[i]; it.up += (1, 2, 1, 1, 0, 0, 0, -1, -1)[i]; yield      # it hangs, jaw open, turns about to where he is now
    got = []; xa, ya, ua = it.x, it.y, it.up; n = 15
    for i in range(n): e = EASE['hang']((i + 1) / n) * .6 + .4 * (i + 1) / n; X, Y, U = palm(me); it.x, it.y, it.up = lerp(xa, X + 12, e), lerp(ya, Y + 1, e), lerp(ua, U + 3, e); st['gape'] = i < 3; st['q'] = -(i // 2) if i < n - 3 else 0; meet(-1); yield
    it.on = False; m.hide = False; keys.stick(); c.jolt = 2; splash(c, me.x + 28, me.y, 14, 180, .4, 200); yield from me.play(Key(P(sink=4, lean=-.22, near=(10, -13), head=(-2, 1), hang=G(-24)), 4, -4, 'snap', ang=-40)); keys.stick(0, -1); yield from me.go(4, 70 - me.y, turn=False, speed=2); keys.stick()
# ---- headless b: his axe, his head stuck in it, blind. who takes a step near him is heard and struck, who stands still is not there for him: for good and for ill
SHUT = HEAD[:5] + grid("""
kbnbnnbWWWWWWk.
kynbnbyWkkWkkk.
knbnnbbyWWWWWk.""") + HEAD[8:]
def f_axe(m, at, ang, k, t, hot):
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); fl = 1 if u > -.05 else -1; q = lambda p, z: (at[0] + k * (p * u - z * fl * v), at[1] + k * (p * v + z * fl * u)); H = q(29, -2); o = {}
    for i in range(3): b = 2 * math.sin(t * .25 + i * 2) + 5 * hot * (i - 1); s = q(26 - 3 * i, -5); o.update(rope([s, (s[0] - fl * 4 - u * 2, s[1] + 3 + i), (s[0] - fl * (8 + b * .5) - u * 3 * i, s[1] + 9 + b)], 1.6, .5, t + i * 7))
    o.update(build([poly((-5, -1.5), (30, -1.5), (30, 1.8), (-5, 1.8)), poly((23, 2), (22, 8), (16, 15), (23, 20), (32, 20), (40, 14), (43, 5), (36, 5), (34, 0), base=(28, 0), to=90), dict(poly((16, 15), (23, 20), (32, 20), (40, 14), (43, 5), (39, 10), (32, 15.5), (23, 16.5), tone='W'), bare=True)], at, ang, k, t, hot)); o.update(face(HEAD if hot or getattr(m, 'wakes', 0) else SHUT, H, fl)); return o
def hears(c, x, y, st):                              # how far he hears: the grass lies bowed away from him, tufts, no line
    T = [(i / 34 * math.tau + .12 * noise2(i, 3, 1), 1 + .07 * noise2(i, 8, 2)) for i in range(34)]
    def d(sc, t):
        k = st['r']; px = {}
        if k <= .05: return
        for i, (a, w) in enumerate(T):
            u, v = math.cos(a), math.sin(a) * .44
            for j in range(-2, 3):
                X, Y = u * 50 * k * w - v * 2 * j, v * 50 * k * w + u * .9 * j; l = 6 - abs(j) * 1.6
                for n in range(round(l)): px[round(X + u * n), round(Y + v * n + n * n * .04)] = 'g' if n < l - 1.6 or i % 3 else 'n'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def trod(c, f, me, n=8):                             # a step: the turf is dented under the foot, red, and a shiver runs through the grass from there to him
    x, y, t0 = f.x, f.y + 1, c.t; dx, dy = me.x + 8 - x, me.y - y; L = math.hypot(dx, dy); u, v = dx / L, dy / L
    def d(sc, t):
        k = t - t0; px = {}
        if k > 22: return
        r = 9 - max(0, k - 14)
        for a in range(-r, r + 1):
            for b in range(-3, 5):
                e = (a / max(1, r)) ** 2 + ((b - .5) / 3.2) ** 2
                if e < 1: px[a, b] = 'w' if e < .55 else 'r' if k < 14 else 'n'
        if k <= n:
            for w in range(3):                       # three bows of grass, one behind the other
                q = L * k / n - 5 * w
                if q < 6: continue
                for j in range(-6 + w, 7 - w): X, Y = u * q - v * j - u * j * j * .1, v * q + u * j * .55 - v * j * j * .1; px[round(X), round(Y)] = 'n' if not w else 'g'; px.setdefault((round(X - u), round(Y - 1)), 'g')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def headless_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy: yield from blow(me, m, -118, 16, P(sink=2, lean=-.24, near=(9, -20), head=(-3, 1), hang=G(-18)), None, (7, 3, 4, 6), near_to(me, c, m, 4), key='light' if key else None, on_=lambda: ([bite(c, f, me.f * 3, 0, 1, dmg=2, jolt=4) for f in reach_(c, m, 4)[:1]], scar(c, me.x + 40, me.y + 2, 10))); return
    keys.tap('heavy') if key else None; X = me.x; LIS = P(sink=5, lean=.1, near=(8, -15), head=(-1, 5), feet=((-6, 0), (6, 0)), hang=G(-10)); st = dict(r=0.0); hears(c, X, me.y, st); near_ = lambda f: ((f.x - X) / 54) ** 2 + ((f.y - 70) / 24) ** 2 < 1
    for i in range(7): st['r'] = EASE['out']((i + 1) / 7) * S_ ** .5; yield from me.play(Key(me.p.mix(LIS, .4), 1, 0, 'line', ang=lerp(me.ang, -128, .4)))
    n = 0; me.calm = False; idle = 0
    for i in range(60):
        me.p = LIS.mix(P(sink=5.6, lean=.1, near=(8, -14.5), head=(-1, 6), feet=((-6, 0), (6, 0)), hang=G(-10)), .5 + .5 * math.sin(i * .45)); W = [f for f in c.foes if f.way and not f.flee and not f.hidden and near_(f)]
        if W:
            f = W[0]; trod(c, f, me)
            for j in range(8): f.speed = min(f.speed, .9); yield      # it goes on, it does not know; the shiver runs to him
            m.wakes = 1; f.way = None; f.stunned = 8; d = max(0, f.x - me.x - 38); y0 = me.y; dy = (f.y - me.y) * .7; m.hot = 5
            for j in range(3): e = (.25, .7, 1)[j]; me.p = LIS.mix(out_((20, -12), 1, 34), e); me.ang = lerp(-128, 24, (.12, .62, 1)[j]); me.x = X + d * e; me.y = y0 + dy * e; me.smearing = True; yield
            me.smearing = False; bite(c, f, 4, .8, .7, dmg=5, jolt=5); scar(c, f.x, f.y + 2, 12); c.stop = 2; yield from wait(3); n += 1; m.wakes = 0
            for j in range(6): e = EASE['both']((j + 1) / 6); me.p = out_((20, -12), 1, 34).mix(LIS, e); me.ang = lerp(24, -128, e); me.x = X + d * (1 - e); me.y = y0 + dy * (1 - e); yield
        idle = idle + 1 if n > 1 else 0
        if idle > 4 or not any(f.way for f in c.foes if not f.flee and not f.hidden) and i > 20: break
        yield
    q = [f for f in c.foes if not f.hidden and not f.flee and abs(f.x - me.x) < 34 and f.x < me.x]
    if q:                                            # the one who never took a step stands behind him, and he has not heard it
        f = q[0]; c.go(f.strike(back=8, go=9)); yield from wait(8); f.vy = -2; yield; me.flash = 2; c.jolt = 4; c.burst('spark', me.x - 8, me.y, 14, 8, 2.4, 0, 90, lift=1.2, life=12); st['r'] *= .7; yield from me.play(Key(P(sink=3, lean=.34, near=(18, -9), head=(3, 2), feet=((-7, 0), (7, 0)), hang=G(30)), 3, 7, 'snap', ang=-60)); st['r'] *= .5; yield from me.play(Key(P(sink=3, lean=.3, near=(17, -9), head=(2, 3), feet=((-7, 0), (7, 0)), hang=G(20)), 6, 1, 'both', ang=-50))
    for i in range(5): st['r'] *= .5; yield from me.play(Key(me.p.mix(me.rest, (i + 1) / 5), 1, 0, 'line', ang=lerp(me.ang, me.restang, (i + 1) / 5)))
    st['r'] = 0
# ---- headless c: the head on a pole. planted it looks where the stick points: in its look they drag their feet; so they come to him one by one
def f_pole(m, at, ang, k, t, hot):
    b = getattr(m, 'stab', 0); X, Y = lerp(at[0] + 10, at[0], b), at[1]; w = math.radians(lerp(-82, ang, b)); u, v = math.cos(w), math.sin(w); lo, hi = lerp(-max(4, -Y - 1), -9, b) * k, lerp(17, 33, b) * k
    o = rope([(X + u * lo, Y + v * lo), (X + u * hi / 2, Y + v * hi / 2), (X + u * hi, Y + v * hi)], 1.1, 1.1, t); o.update(face(HEAD, (X + u * (hi + 5), Y + v * (hi + 5)), 1 if u > -.2 else -1, 0, hot)); o[round(X + u * lo), round(Y + v * lo)] = 'W'; tip = hi + 13; o.update(ink({(round(X + u * (tip + j / 2)), round(Y + v * (tip + j / 2))): 'W' for j in range(8)})); return {**ink({(round(X + u * j / 2 + a), round(Y + v * j / 2)): 'b' for j in range(-2, 3) for a in (0, 1)}), **o}
def level_(m, n0=6, hold=7, n1=6):                    # the pole comes down to thrust, and stands again after
    for i in range(n0): m.stab = EASE['both']((i + 1) / n0); yield
    yield from wait(hold)
    for i in range(n1): m.stab = 1 - EASE['both']((i + 1) / n1); yield
def headless_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy: c.go(level_(m)); yield from blow(me, m, -30, 2, P(sink=3, lean=-.24, near=(5, -13), hang=G(-18)), out_((22, -12), 1, 30), (6, 3, 4, 6), near_to(me, c, m, 12), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 3.4, 0, .9, way=0, wide=70, dmg=2) for f in reach_(c, m, 16)[:1]]); return
    keys.tap('heavy') if key else None; keys.stick(1); x, y = me.x + 30, me.y - 8; yield from me.play(Key(P(sink=0, lean=-.16, near=(13, -25), head=(-2, 1), hang=G(-18)), 7, -2, 'both', ang=-80)); yield from me.play(Key(P(sink=6, lean=.24, near=(20, -14), head=(1, 1), feet=((-6, 0), (7, 0)), hang=G(20)), 2, 6, 'snap', ang=-88)); m.hide = True; c.jolt = 3; sod(c, x, y, 10); st = dict(k=0.0, open=0)
    def pole(it, t): q = 1.2 * math.sin(t * .9) * max(0, 1 - (t - it.t0) / 9); o = rope([(0, 1), (q / 2, -14), (q, -28)], 1.2, 1.2, t); o.update(face(GAPE if (t - it.t0) % 30 < 9 else HEAD, (q, -33), 1, 0)); o.update(ink({(round(q), -41 - j): 'W' for j in range(4)})); return o
    it = Loose(c, pole, x, y, 0, 0); L = 88 * S_ ** .5; W = lambda a: 6 + a * .13
    B = {}                                           # what it looks at lies flat: blades combed away from it, close as a pelt, dark roots along its torn rim, a paler ripple creeping outwards
    for b in range(-24, 25):
        for a in range(12, round(L) + 5):
            j = a + 5 * noise2(b, 2, 4); w = W(a) * min(1, .2 + ((a - 12) / 12) ** .6) + 5 * (soft(a, 3 if b < 0 else 40, 7) - .5); d = w - abs(b); q = noise2(int(j) // 8, b, 9)
            if d > 0: B[a, b] = 'n' if d < 1.2 and (a + (b > 0) * 3) % 9 < 6 and q > .2 else 'l' if j % 8 < 2 or q < .24 else 'n' if q > .95 else 'g'
    for a, s in ((a, s) for a in range(16, round(L) + 5) for s in (-1, 1) if a % 7 == (s > 0) * 3):      # along the rim the blades stand bent outward and on
        w = max((abs(b) for b in range(-24, 25) if b * s > 0 and (a, b) in B), default=0); w and B.update({(a + i, s * (w + 1 + i * 2 // 3)): 'n' if i < 2 else 'g' for i in range(4 + a % 2)})
    def look(sc, t):
        far = (L + 6) * st['k']; px = {(a, b): 'l' if c_ == 'g' and (a - t * .9 + 4 * noise2(b, 7, 3)) % 46 < 3 else c_ for (a, b), c_ in B.items() if a < far - 16 * noise2(b, 5, 2) ** 2}
        sc.flat(Cell(px, True), x, y) if px else None
    c.each.append(look); seen = lambda f: 6 < f.x - x < L * st['k'] and abs(f.y - y) < W(f.x - x) + 2; H = [f for f in c.foes if not f.flee and not f.hidden]; free = lambda: [f for f in H if not f.hidden and not seen(f)]
    def slow():
        while it.on:
            for f in H: s = seen(f); f.speed = .75 if s else 2.4; s and f.way and c.t % 9 == 2 and scar(c, f.x + 7, f.y + 1, 5, -1, 14)
            yield
    c.go(slow())
    for i in range(6): st['k'] = EASE['out']((i + 1) / 6); yield from me.play(Key(P(sink=3, lean=.02, near=(13, -14)), 1, -.6, 'line', ang=-40))
    for f in H: f.way = (x + 14, f.y) if abs(f.y - y) < 9 else (me.x + 32, f.y)
    m.to('quick', 5); m.hide = False; yield from wait(10); keys.stick(0, 1); yield from me.go(2, 14, speed=1.6, turn=False); keys.stick(1); f = min((f for f in H if f.y > y + 9), key=lambda f: f.x)
    for i in range(30):
        if f.x - me.x < 44: break
        me.p = me.rest.mix(P(sink=4, lean=-.12, near=(9, -13), hang=G(-14)), min(1, i / 5)); yield
    yield from blow(me, m, -110, 14, n=(4, 3, 4, 4), go=6, on_=lambda: (bite(c, f, 3, .9, .9, dmg=5, jolt=5), setattr(c, 'stop', 1)))      # the free one is here first, alone
    keys.stick(0, -1); yield from me.go(x - 26 - me.x, y + 1 - me.y, speed=2.4, turn=False); keys.stick(1); g = min((q for q in H if not q.hidden), key=lambda q: q.x, default=None); m.hide = True; yield from me.play(Key(P(sink=3, lean=.12, near=(19, -15), head=(1, 0)), 3, 0, 'both')); keys.tap('heavy') if key else None      # again: he tears it out and runs it through the slow one
    sod(c, x, y, 8); it.on = False; m.to('headless', 4, 1.0); m.hide = False; yield from me.play(Key(P(sink=4, lean=-.26, near=(6, -15), head=(-3, 1), hang=G(-22)), 5, -3, 'both', ang=-8)); m.stab = 1; go = max(4, min(30, g.x - me.x - 46)) if g else 10
    for i in range(6): st['k'] = max(0, st['k'] - .17); i < 3 or None
    N = 3; x0 = me.x; p0 = me.p
    for i in range(N): e = (.4, .85, 1)[i]; me.p = p0.mix(out_((23, -13), 1, 34), e); me.x = x0 + go * e; me.ang = lerp(-8, 1, e); me.smearing = True; yield
    me.smearing = False; g and bite(c, g, 4, 1.2, 1, way=0, wide=70, dmg=5, jolt=5); c.stop = 2; st['k'] = 0; yield from me.play(Key(out_((23, -13), 1, 34), 5, 1, ang=2)); c.go(level_(m, 0, 0, 7))
# ---- hellhound a: three heads on one arm. flung, all three leap off together, each down its own lane; it bites where it lands and hangs on
SPOT = ((23, -13), (31, 0), (22, 12))
def f_three(m, at, ang, k, t, hot):
    ang = calm(ang, .7); a = math.radians(ang); u, v = math.cos(a), math.sin(a); H = getattr(m, 'heads', [1, 1, 1]); o = {}; fl = 1 if u > -.1 else -1
    for i in (0, 2, 1):
        p, q = SPOT[i]; q *= fl; g = H[i]; snap = 6 * getattr(m, 'snap', [0, 0, 0])[i]; p += snap; e = (at[0] + k * (p * u - q * v), at[1] + k * (p * v + q * u) + math.sin(t * .22 + i * 2)); s = (at[0] + u * 6, at[1] + v * 6); z = .5 + .5 * g; E = (lerp(s[0], e[0], z), lerp(s[1], e[1], z)); M = ((s[0] + E[0]) / 2, (s[1] + E[1]) / 2 + (-2 if i == 0 else 1)); o.update(rope([at, s, M, E], 2.6, 2.7, t, 2.2, hot))
        if g > .8: o.update(scaled(PUP, (E[0] + 2 * fl, E[1]), fl, t, hot or snap > 3))
        elif k > .5:                                 # cut off flat: the cut is hot, it cools from its rim
            d = math.dist(M, E) or 1; w, z_ = (E[0] - M[0]) / d, (E[1] - M[1]) / d; c0 = 'so' if (t + i) % 6 else 'Ws'; o.update(ink({(round(E[0] + w * a_ * .5 - z_ * b * .5), round(E[1] + z_ * a_ * .5 + w * b * .5)): 'w' if a_ < 1 else c0[1] if abs(b) > 3 or a_ < 2 else c0[0] for a_ in range(-1, 4) for b in range(-6, 7)}))
    return o
def hop(c, me, m, i, way, S_=1.0):                   # one head: hops down its lane; under the arc one is safe, where it lands it bites and does not let go
    x, y, u = palm(me); x += 16; y += (-7, 1, 7)[i]; st = dict(shut=0, sq=0)
    def look(it, t): px = rope([(-5, 1), (-8, -1 + 2 * math.sin(t * .9)), (-12, 1 + 3 * math.sin(t * .9 - 1))], 2.2, .9, t); px.update(scaled(PUP, (0, st['sq']), 1, t, st['shut'] > 0)); return px
    it = Loose(c, look, x, y, u); u0 = u; got = None
    for h in range(3):
        n = 9; x0, y0 = it.x, it.y
        for j in range(n): q = (j + 1) / n; it.x, it.y = x0 + 26 * q, y0 + way * 26 * q; it.up = lerp(u0 if not h else 4, 4, q) + 19 * math.sin(math.pi * q); yield
        got = next(iter(by(c, it.x, it.y, 10, 9)), None); scar(c, it.x, it.y + 2, 7, 1, 40); st['sq'] = 1
        if got: break
        c.burst('turf', it.x, it.y, 1, 3, 1.6, -90, 140, lift=1.6, shape='leaf', rest=10, glow=False); yield; yield; st['sq'] = 0
    if got:                                          # teeth in, it hangs there and tears three times; then its stump has a new one
        st['shut'] = 3; bite(c, got, .4, 0, .5, dmg=1, jolt=3, stun=60); got.shake = 1; dx = -6
        for j in range(24):
            st['shut'] -= 1; it.x = got.x + dx + (j % 8 < 3); it.y = got.y + 1; it.up = got.high + 3 + 1.5 * math.sin(j * 1.6)
            if j % 8 == 7: st['shut'] = 3; burnt(got) if j < 9 else None; bite(c, got, 1, .4 * (j > 20), .3, dmg=1 + 2 * (j > 20), star=j > 20, jolt=2, stun=50)
            yield
        got.shake = 0; it.on = False; splash(c, it.x, it.y, 8, 180, .4, 200); c.go(grown(m, i, 10))
    else:                                            # nobody: it rolls out, goes grey, is ash; that stump stays bare long
        for j in range(8): it.x += 2 * (1 - j / 8); it.up = max(3, it.up - 1); yield
        it.on = False; c.puff(it.x, it.y, 5, 5, 'ybn', 16, vu=.3); c.go(grown(m, i, 16, 14))
def grown(m, i, n, late=0):
    yield from wait(late)
    for j in range(n): m.heads[i] = (j + 1) / n; yield
def hellhound_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:
        keys.tap('light') if key else None; d = near_to(me, c, m, 6); yield from me.play(Key(P(sink=3, lean=-.2, near=(9, -14), hang=G(-16)), 5, -2, 'both', ang=-30)); m.snap = [0, 0, 0]; m.hot = 3; yield from me.play(Key(out_((19, -13), 0, 28), 3, d, 'snap', ang=-2, smear=True))
        for i in (0, 2, 1):                          # one after the other, over, under, and the middle one holds
            m.snap[i] = 1; [bite(c, f, me.f * (.3 if i != 1 else 3), 0, .5 + .5 * (i == 1), high=(16, 9, 5)[i], dmg=1) for f in reach_(c, m, 12)[:1]]; yield; yield; m.snap[i] = .3; yield
        m.snap = [0, 0, 0]; yield from me.settle(6); return
    keys.stick(1); keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=5, lean=-.32, near=(3, -15), head=(-3, 1), hang=G(-26)), 9, -5, 'both', ang=-44)); yield from me.play(Key(out_((22, -13), 1, 34), 2, 8, 'snap', ang=0, smear=True)); m.heads = [0, 0, 0]; c.jolt = 3; X, Y, U = palm(me); embers(c, X + 16, Y, U, 7); [c.go(hop(c, me, m, i, w, S_)) for i, w in enumerate((-.28, 0, .3))]
    yield from me.play(Key(out_((21, -13), 1, 34), 5, 0)); yield from me.play(Key(P(sink=3, lean=.04, near=(14, -13), head=(1, 0)), 8, -2, 'both', ang=-14)); keys.stick()
    for i in range(70):
        if all(h >= 1 for h in m.heads): break
        yield
# ---- hellhound b: a hound on one long neck. where it bites, two go on: a tree of necks out of one arm; no bite, no fork
def f_neck(m, at, ang, k, t, hot):
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); q = lambda p, z: (at[0] + u * p * k - v * z, at[1] + v * p * k + u * z); s = 2 * math.sin(t * .12) * (not hot); e = q(20, 0); fl = 1 if u > -.1 else -1
    o = rope([at, q(6, 3 * fl), q(13, -2 * fl + s * .4), e], 2.6, 3.8, t, 0, hot); H = (e[0] + 8 * u, e[1] + 8 * v - 1); w = math.atan2(e[1] - q(12, 0)[1], e[0] - q(12, 0)[0]); o.update(studded(q(15, -1 * fl), math.cos(w), math.sin(w), 4.4)); o.update(scaled(DOG, H, fl, t, hot)); return o
def hellhound_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:                                    # low in, teeth shut, and it shakes him as a dog shakes a rat
        q = near_to(me, c, m, 6); f = first(c); yield from blow(me, m, 36, 2, P(sink=5, lean=-.12, near=(4, -8), head=(-1, 3), hang=G(-14)), n=(6, 3, 1, 0), go=q, key='light' if key else None, on_=lambda: [bite(c, f, .2, 0, .7, dmg=1, stun=30) for f in reach_(c, m, 12)[:1]])
        for i in range(12):
            s = math.sin(i * 1.25); me.p = me.p.mix(P(sink=3, lean=.1 + .06 * s, near=(19, -13 + 2 * s), head=(2, 0), feet=((-7, 0), (7, 0)), hang=G(26)), .6); me.ang = 2 + 13 * s
            if f and abs(f.x - me.x) < 62: f.x += 1.6 * math.cos(i * 1.25); f.stunned = 12
            if i in (4, 9) and f: bite(c, f, .3, 0, .3, dmg=1, stun=14, star=False)
            yield
        f and bite(c, f, 3, .8, .6, dmg=0, stun=20); yield from me.play(Key(me.rest, 6, how='both', ang=me.restang)); return
    keys.stick(1); met = yield from tree(c, me, m, S_, key)
    if not met:                                        # the first went into nothing: nobody bitten, nothing forks. now one has come into its way
        yield from wait(2)
        yield from tree(c, me, m, S_, key)
    keys.stick()
def tree(c, me, m, S_, key):
    m.hide = False; keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4, lean=-.3, near=(5, -14), head=(-3, 1), hang=G(-24)), 8, -4, 'both', ang=-20)); yield from me.play(Key(out_((21, -13), 0, 30), 2, 6, 'snap', ang=-2, smear=True)); m.hide = True; X, Y, U = palm(me); new = lambda x, y, a, d: dict(x=x, y=y, a=a, l=2.0 if d else 14.0, on=1, d=d, bit=0, wait=3 * (d > 0), kids=0, s=1.0, limp=0); N = [new(X, Y, 0.0, 0)]; got = []; TURN = (42, 24); st = dict(on=1)
    def ends(n): return n['x'] + math.cos(math.radians(n['a'])) * n['l'], n['y'] + math.sin(math.radians(n['a'])) * n['l'] * .62
    def d(sc, t):
        if not st['on']: return
        hx_, hy, hu = palm(me)
        for i, n in sorted(enumerate(N), key=lambda q: q[1]['y']):
            if n['wait'] > 0 or n['l'] < 3: continue
            x1, y1 = ends(n); x0, y0 = (hx_, me.y) if not n['d'] else (n['x'], n['y']); w = 5 * math.sin(t * .55 + i * 2) * min(1, n['l'] / 30) * (n['on'] or .3); A, B = (0, -hu if not n['d'] else -U), (x1 - x0, y1 - y0 - U + n['limp']); g = 3 - .6 * n['d']; mx, my = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2; px = rope([A, (mx - 4, my + w - 3 + n['limp'] * .7), (mx + 6, my - w + n['limp']), B], g, g - .3, t, 3 - n['d'], n['bit'] > 0)
            hd = px if not n['d'] else {}
            if not n['kids']: hd.update(studded((B[0] - 4, B[1]), 1, 0, 3.6) if not n['d'] else {}); hd.update(scaled(DOG if not n['d'] else PUP, (B[0] + 5, B[1] - 1), 1, t, n['bit'] > 0))
            sc.flat(Cell({(round(lerp(0, x1 - x0, r / 30)), round(lerp(0, y1 - y0, r / 30)) + q): 'g' for r in range(31) for q in (0, 1)}, True), x0, y0); sc.put(Cell(body_scale.clear_at(px, me, x0 - me.x, y0 - me.y), True), x0, y0 + 1, shadow=False, z=1 if not n['d'] else -12); n['d'] and hd and sc.put(Cell(hd, True), x0, y0 + 1, shadow=False, z=9)
    c.each.append(d); shut = 0
    for i in range(44):
        live = [n for n in N if n['on']]
        for n in live:
            if n['wait'] > 0: n['wait'] -= 1; continue
            n['l'] += 6.5; x1, y1 = ends(n); q = by(c, x1 + 6, y1, 11, 9, got)
            if q:
                f = q[0]; got.append(f); n['on'] = 0; n['bit'] = 4; bite(c, f, .3, 0, .45, dmg=2, jolt=3, stun=60); f.shake = 1
                if n['d'] < 2: N.extend(new(x1 + 4, y1, n['a'] + s * TURN[n['d']], n['d'] + 1) for s in (-1, 1))
            elif n['l'] > (62, 50, 33)[n['d']] or not 8 < x1 < 168: n['on'] = 0; n['bit'] = 2 * (n['d'] > 0)
        for n in N: n['bit'] -= 1; n['kids'] = n['bit'] <= 0 and any(q['d'] == n['d'] + 1 and abs(q['x'] - 4 - ends(n)[0]) < 1 and abs(q['y'] - ends(n)[1]) < 1 for q in N)
        me.p = me.p.mix(P(sink=4, lean=.16, near=(20, -14), head=(2, 0), feet=((-7, 0), (7, 0)), hang=G(24)), .4); me.x -= .15; yield
        if not live: break
    for f in c.foes: f.shake = 0
    if got:                                          # all shut at once, and tear
        for n in N: n['bit'] = 3
        c.jolt = 5; c.stop = 2; [bite(c, f, 2.4, 1.6, .6, dmg=3, stun=60) for f in got]; yield from wait(4)
    else:                                            # it snaps at air, hangs, and is slow to come home: he stands there with a bare arm
        N[0]['bit'] = 3
        for i in range(8): N[0]['bit'] -= 1; N[0]['limp'] = 9 * EASE['both']((i + 1) / 8); me.p = me.p.mix(P(sink=5, lean=.24, near=(21, -11), head=(2, 2), feet=((-7, 0), (7, 0)), hang=G(16)), .3); yield
    for T, k in ((2, 4), (1, 5), (0, 6 if got else 12)):      # from its ends it is drawn in, neck into neck
        Q = [(n, n['l']) for n in N if n['d'] == T]
        for i in range(k if Q else 0):
            for n, l in Q: n['bit'] = 0; n['l'] = lerp(l, 14 if not T else 2, EASE['both']((i + 1) / k)); n['limp'] *= .85
            me.p = me.p.mix(P(sink=2, lean=-.12, near=(12, -14), hang=G(-14)), .2); yield
        N[:] = [n for n in N if n['d'] != T or not T]
        for n in N: n['kids'] = any(q['d'] == n['d'] + 1 for q in N)
    st['on'] = 0; m.hide = False; me.ang = -10; yield from me.play(Key(me.rest, 5, how='both', ang=me.restang)); return got
# ---- hellhound c: two heads, back to back. he runs between them, one bites left and one right; who stands straight ahead stops him
def f_twin(m, at, ang, k, t, hot):                   # as on a shield: one neck out of his hand, a collar, two heads that look away from each other
    a = math.radians(calm(ang, .5)); u, v = math.cos(a), math.sin(a); fl = 1 if u > -.05 else -1; w = math.radians(getattr(m, 'spin', 0)); C = (at[0] + fl * 24 * k, at[1] + 20 * v * k + 1); o = rope([at, (at[0] + fl * 8, at[1] + 5), (at[0] + fl * 17 * k, C[1] + 5), C], 2.6, 3.8, t, 0, hot); h = []
    for s in (-1, 1): p = s * math.cos(w); q = max(0, p) * hot; h.append((p, (C[0] + fl * (10.5 * p + 9 * q) * k, C[1] - 12 * k - 7 * abs(math.sin(w)) + 9 * q + math.sin(t * .15 + s)), fl if p >= 0 else -fl))
    for p, H, f_ in sorted(h, key=lambda q: q[0]): o.update(rope([C, (C[0] + f_ * 1, C[1] - 5), (H[0] - f_ * 6, H[1] + 4), (H[0] - f_ * 3, H[1] + 2)], 3.4, 3.4, t, 0, hot)); o.update(scaled(DOG, H, f_, t, hot and p > 0))
    o.update(studded((C[0], C[1] + 1), 0, 1, 4)); return o
def hellhound_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy:
        f = first(c); yield from blow(me, m, -70, 4, n=(6, 3, 2, 0), go=near_to(me, c, m, 6), key='light' if key else None, on_=lambda: [bite(c, f, me.f * .5, 0, .8, dmg=1, stun=24) for f in reach_(c, m, 10)[:1]])
        for i in range(5): m.spin = 180 * EASE['both']((i + 1) / 5); me.p = me.p.mix(P(sink=2, lean=-.04, near=(14, -16), hang=G(-10)), .4); yield
        m.spin = 0; m.hot = 3; yield from me.play(Key(out_((21, -14), 0, 32), 2, 5, 'snap', ang=2)); [bite(c, f, me.f * 2.6, .6, .8, dmg=1, stun=24) for f in reach_(c, m, 14)[:1]]; yield from me.play(Key(out_((20, -14), 0, 30), 3, 0), Key(me.rest, 6, how='both', ang=me.restang)); return
    keys.stick(1); keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=6, lean=-.1, near=(7, -12), head=(-1, 3), hang=G(-20)), 6, -4, 'both', ang=-60)); m.hide = True; st = dict(k=0.0, on=1, up=None, lo=None, fling=0, lie=0); me.solid = False
    LOW = lambda w: P(sink=6.5, lean=.42, near=(16 + 5 * math.cos(w + 2.4), -1 - 3 * max(0, math.sin(w + 2.4))), far=(12 + 5 * math.cos(w), -1 - 3 * max(0, math.sin(w))), head=(1, .5 * math.sin(w)), feet=((-3 - 7 * math.sin(w), -3.5 * max(0, math.cos(w))), (3 + 7 * math.sin(w), -3.5 * max(0, -math.cos(w)))), hang=G(44))
    def yoke(sc, t):                                 # a neck out of each shoulder: one over his back, one low before his ribs; his own face runs between them
        if not st['on']: return
        for s, w in ((-1, 'up'), (1, 'lo')):
            f = st[w]; q = 1.5 * math.sin(t * .9 + s + 1); way = ((-1, -36 + q), (0, -39), (-19, -5)) if s < 0 else ((13, 5 + q), (17, -8), (18, 1)); H = way[0]
            for k, to in ((st['fling'], way[1]), (st['lie'], way[2])): H = (lerp(H[0], to[0], k), lerp(H[1], to[1], k))
            R = (-3 - 5 * st['fling'], -17 + 5 * st['lie']) if s < 0 else (1 - 3 * st['fling'], -10); H = (lerp(-4, H[0], st['k']), lerp(-14, H[1], st['k']))
            if f: H = (lerp(H[0], f[0].x - me.x - 7, f[1]), lerp(H[1], f[0].y - f[0].high - me.y - 1, f[1]))
            g = -1 if H[0] < R[0] - 6 else 1; px = rope([R, (R[0] - 5, (R[1] + H[1]) / 2 + 3 * s), (H[0] - 8 * g, H[1] + 2), (H[0] - 3 * g, H[1] + 1)], 2.6, 3.4, t, 2.4); px.update(studded((H[0] - 7 * g, H[1] + 2), g, .2, 3.4)); px.update(scaled(DOG, H, g, t, bool(f) and f[1] > .9))
            if s > 0 or st['lie'] > .5: sc.flat(Cell({(i, j): 'g' for i in range(-11, 12) for j in range(-2, 3) if (i / 11) ** 2 + (j / 2.4) ** 2 <= 1}, True), me.x + H[0] - 2 * g, me.y + max(4, H[1] + 7))
            sc.put(Cell(px if s > 0 else body_scale.clear_at(px, me, 0, -me.lift), True), me.x, me.y, lift=me.lift, shadow=False, z=3 if s > 0 else -3)
    c.each.append(yoke); done = []; v = 1.0; p0 = me.p; hold = 0
    def snap(w, f):                                  # out, shut, dragged along a little, thrown off to its own side
        for q in (.5, 1, 1, 1, 1): st[w] = (f, q); (q == 1 and f not in done) and (done.append(f), bite(c, f, .8, 0, .7, dmg=2, stun=50, jolt=3), burnt(f)); f.x += .6 * (q == 1); yield
        f.hit(.6, -2.2 if w == 'up' else 2.2, 0, 60); f.hits += 2; f.scrap(1) if f.hits >= f.life_ else None; embers(c, f.x, f.y, f.high, 6)
        for q in (.7, .4, .15): st[w] = (f, q); yield
        st[w] = None
    for i in range(40):
        st['k'] = min(1, (i + 1) / 5); v = min(5.4, v + .9) if not (st['up'] or st['lo']) else max(3.4, v - 1); me.p = p0.mix(LOW(i * .95), min(1, (i + 1) / 4)); me.x += v; me.fast = True
        if i % 4 == 0: c.dust(me.x - 8, me.y, 5, 1)
        for f in c.foes:
            if f.hidden or f.flee or f in done: continue
            dx, dy = f.x - me.x, f.y - me.y; w = 'up' if dy < 0 else 'lo'
            if 9 < abs(dy) < 30 and -4 < dx < 24 and not st[w]: st[w] = (f, .1); c.go(snap(w, f))
            elif abs(dy) <= 9 and 0 < dx < 30: hold = f
        if hold or me.x > 150: break
        yield
    if hold:                                         # head on: nothing bites straight ahead. he runs onto it, is flung back, lies open
        c.jolt = 6; c.stop = 2; c.burst('spark', me.x + 18, me.y, 12, 10, 2.6, 180, 110, lift=1.4, life=14); bite(c, hold, 7, dmg=1, stun=12, jolt=6, star=False); hold.flash = 4; hold.shake = 1; sod(c, me.x + 12, me.y, 9); keys.stick(); me.flash = 2; st['up'] = st['lo'] = None; [(setattr(p, 'rest', min(p.rest, 19)), setattr(p, 'vy', min(p.vy, -.9)) if p.y < 62 and not p.down else None) for p in c.pieces]      # what is left of the upper one falls clear of where he lands
        AIR = P(sink=1, lean=-.42, head=(-1, 3), tilt=-14, near=(15, -20), far=(12, -14), feet=((7, -5), (13, -8)), hang=G(40)); DOWN = P(sink=9, lean=-.3, head=(0, 4), near=(-9, -2), far=(9, -4), feet=((5, 0), (12, -1)), hang=G(-10)); n = 12
        for i in range(n): q = (i + 1) / n; me.p = me.p.mix(AIR, .4); me.x -= 3.6 - 2 * q; me.lift = 60 * q * (1 - q); st['fling'] = min(1, q * 2); hold.shake = i < 9; yield      # thrown: up, over, down on his back side
        me.lift = 0; c.jolt = 5; c.dust(me.x, me.y, 9, 1); sod(c, me.x - 4, me.y + 1, 9); c.go(hold.strike(back=12, go=0))
        for i in range(7): me.p = me.p.mix(DOWN, (.7, .7, .5, .5, .5, .5, .5)[i]); me.x -= (3, 2.4, 1.8, 1.2, .7, .3, 0)[i]; st['lie'] = EASE['out']((i + 1) / 7); i < 4 and (scar(c, me.x + 25, me.y + 1, 6, 1, 30), c.dust(me.x - 8, me.y, 2, 1)); yield      # he slides, his heads drop left and right of him
        yield from wait(9); a, b = me.p, P(sink=5, lean=.1, head=(1, 2), near=(9, -5), feet=((-4, 0), (6, 0)))
        for i in range(6): q = EASE['both']((i + 1) / 6); me.p = a.mix(b, q); st['lie'] = 1 - q; st['fling'] = 1 - q; yield
    for i in range(5): st['k'] = 1 - (i + 1) / 5; me.p = me.p.mix(P(sink=2, near=(12, -13)), .4); yield
    st['on'] = 0; me.solid = True; m.big = .3; m.to('hellhound', 5, 1.0); m.hide = False
# ---- imp a: its horns, a fire between them. thrown, whoever it meets has to throw it on, and the stick says where; into the grass and it is out
def f_horned(m, at, ang, k, t, hot):
    g = getattr(m, 'fire', 1); w = getattr(m, 'aim', None); w = max(-150, min(6, -78 + (ang + 34) * 2.3)) if w is None else w; C = (at[0] + 19 * k, at[1] + 1); o = rope([at, (at[0] + 9, at[1] + 5), C], 2.4, 3.2, t, 0, hot); a = math.radians(w); X, Y = C[0] + 13 * k * math.cos(a), C[1] + 13 * k * math.sin(a); fl = {}
    H = [(0, 2), (3, 9), (9, 13), (16, 13), (22, 13.5), (30, 19), (24, 10.5), (17, 8.5), (10, 7.5), (6, 3)]; tip = [(30, 19), (22, 13.5), (20, 13), (21, 9.5), (24, 10.5)]; S = lambda q, s: [(x, y * s) for x, y in q]; put = lambda s: (dict(pts=S(H, s), base=(0, 0), to=math.radians(20 * s), tone=None), dict(pts=S(tip, s), base=(0, 0), to=0, tone='W', bare=True))
    if g > .1: q = flames(r=(3.4 + 2.4 * g) * k, t=t, seed=2); [shard.flame(fl, X + (i - 1) * 4, Y - 1, (9 + 4 * (i == 1) + 2 * ((t // 2 + i) % 2)) * g * k, t, i * 2.1) for i in range(3)]; o.update(ink(fl)); o.update({(round(X) + x, round(Y) + y): v for (x, y), v in q.items()})
    o.update(build([*put(1), *put(-1), poly((-9, -2.5), (-5, -5), (4, -6.5), (7, 0), (4, 6.5), (-5, 5), (-9, 2.5))], C, w, k, t, hot, [(-1, -3, 's'), (0, -3, 's'), (-1, -2, 's'), (-1, 3, 's'), (0, 3, 's'), (-1, 2, 's'), (-6, -1, 'W'), (-6, 1, 'W')])); return o
def point(me, m, dx, dy, n=5):                       # head, hand and horns go where the stick goes
    p0, a0 = me.p, m.aim if m.aim is not None else -78; a1 = math.degrees(math.atan2(dy * .75, dx)) if dx or dy else -78; to = P(sink=2 + dy, lean=.1 * dx - .04, near=(15 + 3 * dx, -14 + 4 * dy), head=(1.6 * dx, 2 * dy), feet=((-6, 0), (6, 0)), hang=G(12 * dx))
    for i in range(n): e = EASE['both']((i + 1) / n); me.p = p0.mix(to, e); m.aim = lerp(a0, a1, e); yield
def fly(c, it, x, y, up, v=6.2, hop_=8):             # a fire on its way, straight to where it was sent
    x0, y0, u0 = it.x, it.y, it.up; n = max(4, round(math.hypot(x - x0, (y - y0) * 1.2) / v)); it.dir = math.atan2((y - y0) - (up - u0), x - x0)
    for i in range(n): q = (i + 1) / n; it.x, it.y, it.up = lerp(x0, x, q), lerp(y0, y, q), lerp(u0, up, q) + hop_ * math.sin(math.pi * q); i % 2 and c.rise_('ember', it.x, it.y, it.up, 1, 2, .5, 14); yield
def ball_(it, t): return flames(r=it.r, t=t, seed=2, way=it.dir, tail=it.tail)
def handed(c, it, f, dx, dy, m, me):                # it has it, it burns, it wants it gone: it draws back and flings it
    f.stunned = 40; f.hit(.4, 0, 0, 40); burnt(f); c.jolt = 2; embers(c, f.x, f.y, f.high, 8); it.tail = 0; it.dir = -math.pi / 2; it.z = 4; it.r += .8; f.dir = 'left' if dx < 0 else 'right'; keys.stick(dx, dy); c.go(point(me, m, dx if dx > 0 else .3, dy if dx > 0 else -.6))
    for j in range(10): b = (0, 0, 1, 2, 3, 4, 5, 5, 1, -4)[j]; f.x += (0, 0, -.6, -.6, -.6, -.4, 0, 0, 2.4, 3)[j] * (dx or 1); it.x = f.x - b * (dx or 1); it.y = f.y + 1; it.up = f.high + (9, 9, 9, 10, 11, 12, 12, 12, 11, 9)[j]; f.shake = 2 < j < 8; yield
    f.shake = 0; f.stunned = 30; it.tail = 9; c.burst('turf', f.x, f.y, 1, 4, 1.8, 180 if dx > 0 else 0, 60, lift=1.4, shape='leaf', rest=12, glow=False)
def imp_a(c, me, m, heavy=False, S_=1.0, key='auto'):
    m.aim = None
    if not heavy: yield from blow(me, m, -84, 6, P(sink=2, lean=-.22, near=(8, -17), head=(-2, 1), hang=G(-18)), None, (6, 3, 4, 6), near_to(me, c, m, 6), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 1.8, 0, .7, dmg=1), burnt(f), embers(c, f.x, f.y, f.high, 8)) for f in reach_(c, m, 10)[:1]]); return
    def fling(dy=0): keys.stick(1, dy); keys.tap('heavy') if key else None; m.aim = None; yield from me.play(Key(P(sink=4, lean=-.3, near=(4, -14), head=(-3, 1), hang=G(-24)), 7, -4, 'both', ang=-60)); yield from me.play(Key(out_((21, -14 + 3 * dy), 0, 32), 3, 6, 'snap', ang=4, smear=True)); m.aim = 34 * dy; r = 6.5 * m.fire ** .5; m.fire = 0; X, Y, U = palm(me); it = Loose(c, ball_, X + 18, Y + 1, U); it.r, it.tail, it.dir = r, 9, 0; return it
    it = yield from fling(); f = first(c); F = [q for q in c.foes if not q.flee and not q.hidden and q.y < 60][:1]; c.go(point(me, m, 1, 0, 6)); yield from fly(c, it, f.x, f.y + 1, f.high + 8, hop_=3); yield from handed(c, it, f, 1, -1, m, me)
    g = F[0]; yield from fly(c, it, g.x, g.y + 1, g.high + 8, hop_=8); yield from handed(c, it, g, -1, 1, m, me); keys.stick(); yield from fly(c, it, me.x + 28, me.y + 1, 26, 6.6, 9); it.on = False; m.fire = 1.45; m.aim = -78; c.jolt = 3; embers(c, me.x + 28, me.y, 22, 10); yield from me.play(Key(P(sink=4, lean=-.2, near=(11, -11), head=(-2, 1), hang=G(-22)), 5, -4, 'snap'))
    it = yield from fling(1); c.go(point(me, m, 1, 1, 5)); yield from fly(c, it, 112, 91, 3, 6.6, 5); it.tail = 0; keys.stick(); c.scorch(it.x, it.y, 8); sod(c, it.x, it.y, 8)      # nobody there: it lies in the grass, sinks, is out
    for i in range(9): it.r = max(1.2, it.r * .84); it.up = 2; yield
    it.on = False; c.puff(it.x, it.y, 5, 4, 'Wyn', 15, vu=.8); c.go(point(me, m, .4, .6, 6)); yield from wait(12); c.go(point(me, m, 0, 0, 7))
    for i in range(14): m.fire = max(0, i / 13); yield   # his horns were dark all that time
    m.aim = None; me.ang = -34
# ---- imp b: its barbed tail. three little ones leap off it and stand; the fire goes round between them, all on their lines burn
def spade(o, e, a, k, hot):
    u, v = math.cos(a), math.sin(a); px = {}
    for i in range(-6, 16):
        for j in range(-8, 9):
            p, z = i * u + j * v, -i * v + j * u; w = (6.2 * (1 - p / 12) if p > 0 else 6.2 + p * 1.6) * k
            if -3 < p < 12 * k and abs(z) <= w: px[round(e[0]) + i, round(e[1]) + j] = 'W' if abs(z) > w - 1.6 and p > 0 or hot else 'b' if z < 0 else 'n'
    o.update(ink(px))
def f_tail(m, at, ang, k, t, hot):
    a = math.radians(ang); fl = 1 if math.cos(a) > -.05 else -1; u, v = math.cos(a), math.sin(a); lag = m.lag * 14 + 1.5 * math.sin(t * .16); q = lambda p, z: (at[0] + k * (u * p - v * z * fl), at[1] + k * (v * p + u * z * fl)); s = .25 if hot else 1; W = [at, q(9, 7 * s), q(18, 3 * s + lag * .4), q(26, -7 * s + lag), q(35, -8 * s + lag)]; o = rope(W, 2.4, 1.3, t, 0, hot); e = W[-1]; d = math.atan2(e[1] - W[-2][1], e[0] - W[-2][0]); g = getattr(m, 'fire', 1)
    fl_ = {}; E = (e[0] + 5 * math.cos(d), e[1] + 5 * math.sin(d)); g > .1 and [shard.flame(fl_, E[0] + (i - 1) * 3.4, E[1] - 1, (8 + 4 * (i == 1) + 2 * ((t // 2 + i) % 2)) * g, t, i * 2.2) for i in range(3)]; o = {**ink(fl_), **o}; spade(o, e, d, k, hot); return o
def imp_b(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy: yield from blow(me, m, -104, 8, P(sink=2, lean=-.26, near=(4, -16), head=(-3, 1), hang=G(-20)), None, (7, 3, 4, 6), near_to(me, c, m, 0), key='light' if key else None, on_=lambda: [(bite(c, f, me.f * 1.6, 0, .7, dmg=1), burnt(f), embers(c, f.x, f.y, f.high, 7)) for f in reach_(c, m, 8)[:1]]); return
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=5, lean=-.2, near=(6, -9), head=(-2, 2), hang=G(-20)), 7, -3, 'both', ang=20)); yield from me.play(Key(out_((20, -17), 0, 30), 3, 5, 'snap', ang=-34, smear=True)); m.hide = True; m.fire = 0; X, Y, U = palm(me); PL = ((68, 48), (156, 54), (108, 93)); st = [dict(show=0, f=1) for _ in PL]
    def small_(i):
        def look(it, t): q = ms.cast(mob.pose('imp', st[i]['show']).px, 2, t); return {(x * st[i]['f'], y): v for (x, y), v in q.items()}
        return look
    L = [Loose(c, small_(i), X + 10, Y, U, 0) for i in range(3)]; H = [(X + 10, Y, U)] * 3
    def leap(it, i, x, y, back=False):
        x0, y0, u0 = it.x, it.y, it.up; n = 11; st[i]['show'] = 8 if not back else 2; st[i]['f'] = 1 if x > x0 else -1
        for j in range(n): q = (j + 1) / n; X, Y, U = palm(me) if back else (x, y, 0); X += 14 * back; it.x, it.y, it.up = lerp(x0, X, q), lerp(y0, Y, q), lerp(u0, U, q) + 18 * math.sin(math.pi * q); yield
        if back: it.on = False
        else: st[i]['show'] = 3; scar(c, it.x, it.y + 1, 7, 1, 30); c.thud(it.x, it.y, .3)
    [setattr(q, 'on', False) for q in L]
    def off(i): yield from wait(9 * (1, 0, 2)[i]); L[i].on = True; L[i].x, L[i].y, L[i].up = palm(me); L[i].x += 10; yield from leap(L[i], i, *PL[i])      # one, and one, and one
    [c.go(off(i)) for i in range(3)]; c.go(me.play(Key(P(sink=2, near=(14, -15), lean=-.05), 9, -2, 'both', ang=-30))); yield from wait(21); yield from me.play(Key(P(sink=3, lean=-.24, near=(5, -17), hang=G(-20)), 4, -2, 'both'))
    X, Y, U = palm(me); it = Loose(c, ball_, X, Y + 1, U + 4); it.r, it.tail, it.dir = 6, 9, 0; c.go(me.play(Key(out_((20, -15)), 3, 3, 'snap'), Key(P(sink=2, near=(14, -14)), 8, -2, 'both'))); yield from fly(c, it, PL[0][0], PL[0][1] + 1, 18, 6.5, 6); T = [c.t]
    lines = []
    def fireline(sc, t):                             # the way it went burns on in the grass, low, going out
        for (x0, y0), (x1, y1), t0, n in lines:
            for i in range(9):
                q = (i + .5) / 9; k = (t - t0) - q * n
                if not 0 < k < 24: continue
                px = {}; h = min(1, k / 3) * (1 - k / 24); shard.flame(px, 0, 0, 3 + 9 * h, t, i * 1.7); sc.flat(Cell({(a, b): 'n' for a in range(-3, 4) for b in (0, 1) if (a + i) % 4}, True), lerp(x0, x1, q), lerp(y0, y1, q)); sc.put(Cell(ink(px), True), lerp(x0, x1, q), lerp(y0, y1, q) + 1, shadow=False, z=-1)
    c.each.append(fireline); at = 0
    def leads():                                     # his head and his hand go with the fire
        while it.on: dx, dy = (it.x - me.x - 60) / 50, (it.y - me.y) / 22; me.p = me.p.mix(P(sink=2 + dy, lean=.03 + .08 * dx, near=(16 + 3 * dx, -14 + 5 * dy), head=(1 + dx, 2 * dy), feet=((-6, 0), (6, 0)), hang=G(10 * dx)), .3); yield
    yield from wait(2); c.go(leads())
    for r in range(4):
        st[at]['show'] = 1; st[at]['f'] = 1 if PL[(at + 1) % 3][0] > PL[at][0] else -1
        for j in range(2): it.up = 18 + j * 2; yield
        st[at]['show'] = 4; to = (at + 1) % 3; A, B = PL[at], PL[to]; st[to]['show'] = 3; st[to]['f'] = 1 if A[0] > B[0] else -1; n = max(4, round(math.hypot(B[0] - A[0], (B[1] - A[1]) * 1.2) / 8)); lines.append((A, B, c.t, n)); got = []; g = fly(c, it, B[0], B[1] + 1, 14, 8, 2)
        for _ in g:
            for f in by(c, it.x, it.y, 10, 8, got): got.append(f); bite(c, f, .5, 0, .7, dmg=1, stun=30, star=False); burnt(f); embers(c, f.x, f.y, f.high, 8); c.jolt = 2
            it.r = max(3.4, it.r - .04); yield
        at = to
    it.on = False; embers(c, it.x, it.y, 14, 10); c.jolt = 4; [(bite(c, f, 1.2, 1.4, .5, dmg=3, stun=70), embers(c, f.x, f.y, f.high, 8)) for f in c.foes if f.burn and not f.flee and not f.hidden]; c.puff(it.x, it.y, 16, 5, 'Wyb', 18, vu=.4); [c.go(after(3 * i, leap(L[i], i, 0, 0, True))) for i in range(3)]; yield from me.play(Key(P(sink=1, near=(15, -15)), 12, 0, 'both', ang=-30)); m.hide = False
    for i in range(6): m.fire = (i + 1) / 6; yield
# ---- imp c: a small one crouched on his fist. it leaps on a foe's back and rides him: the stick drives him, burning, into the others
GOBLIN = grid("""
......kkkkkkk.........
....kkWWWWWWWkk.......
...kWWyykkkyyWWk......
..kWyk.....kkyWWk.....
..kk.........kyWk.....
............kkyWkk....
...........kbyyybbk...
.kk........knbbssbbkk.
kWWk......kknnnssnbbyk
kyWWk...kkbbknnnnnnnnk
.kyykk.kbyybbkwWkWkWk.
..kkbkkbybbbnnkrrrrk..
...knkbybbnnnnnkWkWk..
...kbkbybnnbbnnnkkkk..
...knbkbnnkbybnnkbbk..
....knnknnnkbbbkkbnkk.
.....kkknnnnkbbbkbbnbk
......kbbnnnnkkkkkWkWk
......kknnkbbnk.......
.......kWkWkWkk.......""")
def goblin(at, t, k=1.0, fl=1, hot=False):           # a small one of his scales: hunched back, one long pale horn laid back over it, a barb behind, two lights for eyes
    if k < .75: return {}
    return scaled(GOBLIN, (at[0], at[1] - 9 + (t // 9) % 2 * (not hot)), fl, t, hot)
def f_perch(m, at, ang, k, t, hot):
    a = math.radians(calm(ang, .6)); u, v = math.cos(a), math.sin(a); fl = 1 if u > -.05 else -1; e = (at[0] + 17 * k * fl, at[1] + 14 * k * v + 2); o = rope([at, (at[0] + 9 * fl, at[1] + 4 + 6 * v), e], 2.4, 3, t, 2.4, hot); o.update(goblin((e[0] + (2 + 8 * hot) * fl, e[1] - 1 + 5 * hot), t, k, fl, hot)); return o
def imp_c(c, me, m, heavy=False, S_=1.0, key='auto'):
    if not heavy: yield from blow(me, m, -88, 10, P(sink=2, lean=-.24, near=(5, -17), head=(-3, 1), hang=G(-18)), None, (6, 3, 4, 6), near_to(me, c, m, 4), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.2, .6, .8, dmg=1, stun=20) for f in reach_(c, m, 10)[:1]]); return
    keys.stick(1); keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=5, lean=-.28, near=(5, -12), head=(-3, 2), hang=G(-24)), 8, -4, 'both', ang=-30)); yield from me.play(Key(out_((20, -18), 0, 32), 3, 6, 'snap', ang=-30, smear=True)); m.hide = True; X, Y, U = palm(me); st = dict(fl=1, hot=0, fire=0.0)
    def spit(t):                                     # its own fire: it swells before its teeth in the leap, and is spat down into the back it lands on
        k = st['fire']; q = max(0, k - 1); return {} if not 0 < k < 2 else shard.lay(flames(r=1.6 + 2.6 * min(1, k), t=t, seed=5, way=math.pi / 2, tail=5 * min(1, q * 2)), (round((9 - 5 * q) * st['fl']), round(-7 + 14 * q)))
    it = Loose(c, lambda i_, t: {**goblin((0, 0), t, 1, st['fl'], st['hot'] > 0), **spit(t)}, X + 16, Y + 1, U); f = first(c); x0, y0, u0 = it.x, it.y, it.up; f.stunned = 12; [setattr(q, 'high', 10) for q in c.foes if q.high == 9]      # an odd height tears the game's flame into stripes
    c.go(me.play(Key(P(sink=2, lean=.04, near=(17, -15), head=(1, 0), feet=((-6, 0), (6, 0))), 9, -2, 'both')))
    for i in range(9): q = (i + 1) / 9; it.x, it.y, it.up = lerp(x0, f.x, q), lerp(y0, f.y + 1, q), lerp(u0, f.high + 5, q) + 16 * math.sin(math.pi * q); st['fire'] = max(0, q - .3) / .7; yield
    st['hot'] = 3; it.shade = False; bite(c, f, .2, 0, .5, dmg=1, stun=14, jolt=4, star=False); f.shake = 1; sit = lambda j: (setattr(it, 'x', f.x - 2 * f.f), setattr(it, 'y', f.y + 1), setattr(it, 'up', f.high + 5 + 1.6 * abs(math.sin(j * .9))), st.update(fl=f.f, hot=st['hot'] - 1))
    for j in range(12): sit(j); st['fire'] = 1 + (j + 1) / 4 if j < 3 else 0; j in (3, 6) and (burnt(f), embers(c, f.x, f.y, f.high + 4, 9)); yield      # it bucks, the small one holds on and spits its fire into its back
    f.shake = 0; me.calm = False
    for dx, dy in ((1, -1), (0, 1)):                 # the foe runs where the stick points; whom it meets is rammed, and it is hurt itself
        keys.stick(dx, dy); f.dir = 'right' if dx >= 0 else 'left'; v = .5; met = None; to = P(sink=2 + dy, lean=.06, near=(18, -14 + 6 * dy), head=(1.5, 2 * dy), feet=((-6, 0), (6, 0)), hang=G(12))
        for j in range(26):
            v = min(4.2, v + .6); L = math.hypot(dx, dy * .8); f.stunned = 0; f.vx = f.vy = 0; f.x += v * dx / L; f.y += v * dy * .62 / L; f.steps += 2; sit(j); me.p = me.p.mix(to, .3); j % 2 or scar(c, f.x - 6 * dx, f.y + 1, 4, 1, 18); j % 2 and c.rise_('ember', f.x, f.y, f.high + 6, 1, 2, .5, 14)
            met = next((q for q in by(c, f.x + 8 * dx, f.y + 4 * dy, 17 if dx else 24, 9 if dx else 8, (f,))), None)
            if met or not 16 < f.x < 160 or not 45 < f.y < 91: break
            yield
        if met: bite(c, met, 3.4 * dx + .6, 1.4, .8, dmg=5, stun=60, vy=.8 * dy * (not dx), jolt=5); burnt(met); c.stop = 2; st['hot'] = 3; f.stunned = 8; sod(c, met.x, met.y, 9); f.hits += 1
        for j in range(5): sit(j); f.x -= 1.4 * dx; yield
    keys.stick(); keys.tap('heavy') if key else None; x0, y0, u0 = it.x, it.y, it.up; bite(c, f, 1.6, 1.8, .7, dmg=9, stun=60, jolt=4); embers(c, f.x, f.y, f.high, 12); it.shade = True; st['fl'] = -1; st['hot'] = 0; n = 14
    for i in range(n): q = (i + 1) / n; X, Y, U = palm(me); it.x, it.y, it.up = lerp(x0, X + 17, q), lerp(y0, me.y + 1, q), lerp(u0, U + 2, q) + 24 * math.sin(math.pi * q); st['fl'] = -1 if i < n - 3 else 1; me.p = me.p.mix(P(sink=1, near=(13, -13), head=(0, -1)), .25); yield
    it.on = False; m.hide = False; me.ang = -20; c.jolt = 1; yield from me.play(Key(P(sink=4, lean=-.1, near=(12, -9), head=(-1, 1)), 3, -2, 'snap', ang=-10))
# ---- into the tables: a key an idea; the learnt mob's kind stays, its shape is the idea's as long as the scene runs
FORM = dict(headless_a=(f_head, 27), headless_b=(f_axe, 33), headless_c=(f_pole, 34), hellhound_a=(f_three, 28), hellhound_b=(f_neck, 27), hellhound_c=(f_twin, 33), imp_a=(f_horned, 27), imp_b=(f_tail, 35), imp_c=(f_perch, 30))
DO = dict(headless_a=headless_a, headless_b=headless_b, headless_c=headless_c, hellhound_a=hellhound_a, hellhound_b=hellhound_b, hellhound_c=hellhound_c, imp_a=imp_a, imp_b=imp_b, imp_c=imp_c)
FLAT = prof((0, 2, 2), (1, 2, 2))
for n_, (f_, l_) in FORM.items(): shard.SHAPES[n_] = shp((l_ / 1.32, 0, 0, 0, FLAT)); ms.FORMS[n_] = f_; shard.SKILL[n_] = DO[n_]
TEACH = dict(headless=((90, 66), (96, 64)), hellhound=((86, 66), (104, 62)), imp=((80, 62), (92, 58)))
WHERE = dict(                                        # who else stands there: for the light, then where they stand for the heavy; what is said
    headless_a=(((98, 72, 'crab'), (134, 66, 'imp'), (122, 92, 'crab')), ((100, 66), (130, 66), (86, 90)), 'light: it is swung, it bites', 'heavy: out along the stick, home to him'),
    headless_b=(((92, 72, 'crab'), (158, 56, 'imp'), (14, 86, 'crab')), ((104, 76), (158, 56), None), 'light: a chop from over his head', 'heavy: he hears each step, not who stands'),
    headless_c=(((96, 72, 'crab'), (161, 62, 'crab'), (161, 89, 'crab')), (None, (161, 62), (161, 89)), 'light: a long thrust', 'heavy: in its look they are slow. again: home'),
    hellhound_a=(((90, 72, 'crab'), (134, 50, 'imp'), (119, 90, 'crab')), ((104, 91), (133, 50), (119, 70)), 'light: three bites, one after the other', 'heavy: all leap off, and hang on to one each'),
    hellhound_b=(((92, 72, 'crab'), (130, 52, 'imp'), (130, 92, 'crab')), ((98, 88), (128, 50), (128, 92)), 'light: it bites and shakes him', 'heavy: only out of a bite two go on'),
    hellhound_c=(((90, 72, 'crab'), (134, 45, 'imp'), (158, 72, 'banger')), ((82, 92), (95, 44), (158, 71)), 'light: a bite, and the other one too', 'heavy: between them. straight on it stops him'),
    imp_a=(((90, 72, 'crab'), (130, 52, 'crab'), (148, 82, 'crab')), ((96, 64), (130, 50), (148, 82)), 'light: a thrust, horns and fire', 'heavy: who has it throws it on. missed: out'),
    imp_b=(((92, 72, 'crab'), (118, 57, 'banger'), (138, 78, 'crab')), ((88, 68), (114, 57), (135, 74)), 'light: a lash, it burns', 'heavy: they pass the fire, their lines burn'),
    imp_c=(((92, 72, 'crab'), (134, 50, 'crab'), (122, 91, 'crab')), ((96, 71), (134, 50), (120, 91)), 'light: it flies at one, claws first', 'heavy: it rides one, the stick drives him'))
LEARN = dict(headless_a='hold light on the headless: his head', headless_b='hold light on the headless: his axe', headless_c='hold light on the headless: his head, staked', hellhound_a='hold light on a hellhound: three heads', hellhound_b='hold light on a hellhound: one long neck', hellhound_c='hold light on a hellhound: two, back to back', imp_a='hold light on an imp: its horns, a fire', imp_b='hold light on an imp: its tail', imp_c='hold light on an imp: a small one')
LIFE = dict(hellhound_a=(9, 6, 4), hellhound_b=(6, 4, 4), hellhound_c=(5, 4, 99), headless_c=(2, 4, 4), headless_b=(4, 4, 9), imp_a=(5, 5, 5), imp_b=(5, 99, 5), imp_c=(9, 4, 4))      # a light's foe that would lie about in the heavy is gone by then
def enter(name, F):                                  # who moves by himself while he plays the heavy
    if name == 'headless_b': yield from wait(7); F[1].speed = 1.5; F[1].way = (52, 74); yield from wait(3); F[2].speed = 2.0; F[2].way = (52, 63)
    if name == 'hellhound_b': yield from wait(28); F[1].speed = 2.0; F[1].way = (92, 71)
def gallery(name):
    kind = name[:-2]
    def scene_(level):
        shard.SHAPES[kind] = shard.SHAPES[name]; ms.FORMS[kind] = ms.FORMS[name]; more, stand, l_say, h_say = WHERE[name]; (tx, ty), (fx, fy) = TEACH[kind]; c, me, m, F = shard.stage_(level, [(fx, fy, kind), *more], x=40); X = me.x; T = F[0]; T.way = (tx, ty); T.speed = 1.6; m.heads = [1, 1, 1]; m.snap = [0, 0, 0]; m.glow = m.fire = 1; m.stab = m.wakes = m.spin = 0; m.aim = None
        for f, n in zip(F, (99, *LIFE.get(name, (4, 4, 4)))): f.life_ = n
        for f in F[1:]: f.dir = 'right' if f.x < me.x else 'left'
        def go():
            keys.say(LEARN[name]); yield from me.stand(4); T.show = 'wind'; yield from wait(3); yield from shard.learn(c, me, m, T, True); T.show = T.way = None; keys.say(l_say); T.free = T.flee = True; T.stunned = 0; T.way = (212, 44); T.speed = 2.6
            yield from me.play(Key(me.rest, 3, 0, 'both', ang=me.restang)); yield from DO[name](c, me, m); d = X - me.x; keys.say(h_say)
            for f, at in zip(F[1:], stand): f.stunned = min(f.stunned, 4); f.speed = 2.2; f.way = at
            yield from me.play(Key(me.rest, 8, d * me.f, 'both', ang=me.restang)); yield from wait(9 if name == 'hellhound_c' else 3)
            if name != 'headless_b': shard.quiet(F[1:])
            [setattr(p, 'rest', min(p.rest, 4)) for p in c.pieces]; c.go(enter(name, F)); yield from DO[name](c, me, m, True); keys.stick(); m.hide = False
            if abs(me.x - X) > 40: yield from shard.home(c, me, m, X, 70, 1); yield from me.stand(8); return
            m.to(kind, 5, 1.0); x0, y0 = me.x, me.y; c.go(shard.back(me, x0, X, 10)); yield from me.settle(9)
            if abs(me.y - 70) > 1: yield from me.go(0, 70 - me.y, turn=False, speed=2)
            yield from me.stand(10)
        return shard.film(c, go())
    return scene_
for n_ in FORM: shard.SCENES[n_] = gallery(n_)
SCENES = {n: scale.on(n) for n in FORM}; LEVELS = {n: (2,) for n in FORM}
if __name__ == '__main__':                           # all nine in his hand, and flat in black
    from PIL import Image
    ms.wear(2); o = Image.new('RGB', (9 * 80, 180), (134, 193, 74))
    for j, n in enumerate(FORM):
        for r, (ang, hot) in enumerate(((-34, False), (0, True), (-34, False))):
            c, me, m, F = shard.stage_(2, [], x=22); m.heads = [1, 1, 1]; m.snap = [0, 0, 0]; shard.know(m, n); me.ang = ang; m.stab = 1.0 if hot else 0; px = me.cell().px if 0 else {}; from alien import cell as body
            h = me.hand(); px = {**me.cell().px}; at = (h[0] + 1, h[1]); px.update(ms.FORMS[n](m, at, ang, 1, 9, hot))
            for (x, y), v in px.items():
                if 0 <= 80 * j + 22 + x < 80 * (j + 1) and 0 <= 48 + 60 * r + y < 180: o.putpixel((80 * j + 22 + x, 48 + 60 * r + y), (0, 0, 0) if r == 2 else stage.RGB[v])
    S = f'{ROOT}/agent/scratch/alien/shape_b'; o.resize((1440, 360), 0).save(f'{S}/nine.png')
