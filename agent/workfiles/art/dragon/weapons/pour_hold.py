# pour_hold.py: chapter pour, round 4 mended: what looks out of the held pool, its dark skin, the closed ring, the torn flags of level 3, how wrecks and foes leave the view
import types
from pour_melt import *
EASE['shoot'] = lambda t: 1 - (1 - t) ** 2
def crescent(px, root, tip, bow, w, tones='sow'):   # a horn: thick at its root, bowed, dark below
    mx, my = (root[0] + tip[0]) / 2 + bow[0], (root[1] + tip[1]) / 2 + bow[1]; n = 26; body = {}
    for i in range(n + 1):
        u = i / n; x = (1 - u) ** 2 * root[0] + 2 * u * (1 - u) * mx + u * u * tip[0]; y = (1 - u) ** 2 * root[1] + 2 * u * (1 - u) * my + u * u * tip[1]; r = w * (1 - u) ** .7 + .35
        for a in range(fl(x - r), fl(x + r) + 1):
            for b in range(fl(y - r), fl(y + r) + 1):
                if (a - x) ** 2 + (b - y) ** 2 <= r * r + .2: body[a, b] = tones[2] if u < .16 else tones[0] if b - y < r * .25 else tones[1]
    for a, b in body:
        for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)): q in body or px.__setitem__(q, 'k')
    px.update(body)
def ell(px, x, y, rx, ry, v): [px.__setitem__((a, b), v(a - x, b - y) if callable(v) else v) for a in range(fl(x - rx), fl(x + rx) + 1) for b in range(fl(y - ry), fl(y + ry) + 1) if ((a - x) / rx) ** 2 + ((b - y) / ry) ** 2 <= 1]
def brow(turn, L, t, blink=False):                  # his head above the melt to the cheek: both eyes under one hard brow, both horns; turn -1 left 0 at the viewer 1 right
    q = turn; px = {}; a_ = abs(q); H = (.8, .92, 1.)[L - 1]; c = 5.2 * q
    for i in sorted((-1, 1), key=lambda i: i * q, reverse=True): crescent(px, (i * (5.5 - a_) - 1.5 * q, -11), (i * (19 - 9 * a_ * (i * q > 0) - 2 * a_) * H - 9 * q, -19 - 4 * H - (2 * a_ if i * q > 0 else 0)), (i * 3 - 2 * q, 5.5), 2.5)
    skull = {}; ell(skull, 0, -7, 8.2, 6.6, lambda a, b: 'w' if a * (q or -1) < -4.5 or b > 3 else 'r'); ell(skull, c * 1.25, -3.2, 5.6 + 1.6 * a_, 4.6, lambda a, b: 'w' if b > 1.6 else 'r')
    rim = {(a + x, b + y) for a, b in skull for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(skull); [px.__setitem__(p, 'k') for p in rim]; px.update(skull)
    for i in (-1, 1):
        w = 5.4 - 1.9 * max(0, i * q); x0 = c * .8 + i * 1.4
        for j in range(fl(w) + 1):
            x = fl(x0 + i * j); y = fl(-8.2 - j * .55); px[x, y - 1] = 'k'; px[x, y - 2] = 'r' if j < 2 else 'o'; px[x, y] = 'k'
            if 1 <= j < w - .4 and not blink: px[x, y] = 'W' if j in (2, 3) else 's'; px[x, y + 1] = 's' if j < 3 else 'o'; px[x, y + 2] = 'k'
    for j in range(4): px[fl(c * .5), -13 + j] = 'k' if j % 3 == 0 else 'w'        # the ridge between the brows
    for i in (-1, 1): px[fl(c * 1.5 + i * (2.6 - a_) + 1.6 * q), -4] = 'k'; px[fl(c * 1.5 + i * (2.6 - a_) + 1.6 * q), -3] = 'o'
    return px
class Look:
    """he looks out of the held pool: up 0..1; to(way) turns the head to the stick; rings of melt go out where it stands, the skin parts round it; bubbles rise and burst"""
    def __init__(s, c, me): s.c, s.me, s.up, s.turn, s.want, s.B, s.t0 = c, me, 0., me.f * .8, me.f * .8, [], c.t; s.rnd = random.Random(4); c.each.append(s.draw)
    def at(s): return s.me.x + s.me.f * 13, s.me.y + 2
    def comes(s, n=5, up=1.):
        a = s.up
        for i in range(n): s.up = lerp(a, up, EASE['both']((i + 1) / n)); yield
    def skin(s, g, X, Y, D, t):
        hx, hy = s.at(); f = s.me.f; d = np.hypot(X - hx, (Y - hy) * 2) + (nz(X * .3 + 2, Y * .5 + t * .1) - .5) * 7; m = nz(X * .06 + 9 - f * t * .014, Y * .15 + t * .012); m2 = nz(X * .075 + 31 - f * t * .014, Y * .11 - t * .012); e = np.minimum(np.abs(m - .5), np.abs(m2 - .42) * 1.7); on = (D > 2.6 + 2.2 * nz(X * .16 + 5, Y * .3)) & (d > 13 * max(.3, s.up)); k = .55 + .45 * math.sin(t * .22)
        g = np.where(on, np.where(e < .010 + .008 * k, 'o', np.where(e < .028 + .010 * k, 'r', np.where(e < .046, 'w', 'k'))), g); top = on & (e >= .046) & shift(e < .046, 0, 1); return np.where(top, 'n', g)
    def draw(s, sc, t):
        F = s.me.flood
        if s.up <= .02 and not s.B: return
        s.turn += max(-.34, min(.34, s.want - s.turn)); x, y = s.at(); L = s.me.level; b0 = 3 + fl((1 - s.up) * 17 + .8 * math.sin(t * .24)); px = {(a, b + b0): v for (a, b), v in brow(s.turn, L, t).items() if b + b0 <= 0}
        if px:
            foot = [a for a, b in px if b >= -1]
            if foot:
                l, r = min(foot) - 2, max(foot) + 2
                for a in range(l, r + 1): px[a, 0] = 's' if noise2(a // 2, t // 3, 3) > .35 else 'o'; px[a, 1] = 'o' if noise2(a // 2, t // 3, 5) > .3 else 'r'
                w = 3 + t // 3 % 5; [px.__setitem__((a, 2 + (t // 3 % 5 > 2)), 'r') for a in range(l - w + 4, r + w - 3) if noise2(a // 3, t // 3 // 5, 7) > .35]
            sc.put(Cell(px, True), fl(x), fl(y), shadow=False, z=s.me.z + .9)
        if s.up > .6 and F.mask and t % 7 == 0 and len(s.B) < 3:
            on, x0, y0 = F.mask; q = [(a, b) for b, a in zip(*np.nonzero(on)) if abs(a + x0 - x) > 17 and 3 < b < on.shape[0] - 5]; q and s.B.append((*[u + v for u, v in zip(s.rnd.choice(q), (x0, y0))], t, s.rnd.uniform(2.6, 4.4)))
        for a, b, t0, r in s.B:
            k = (t - t0) / 9; R = r * min(1, .35 + k); g = {}; h = R * .9
            if k <= 1: ell(g, 0, -h * .5, R, h, lambda u, v: 's' if v < -h * .45 and u < 0 else 'o' if v < h * .1 else 'r'); g = {q: v for q, v in g.items() if q[1] <= 1}; o = {(u + i, v + j) for u, v in g for i, j in ((1, 0), (-1, 0), (0, -1))} - set(g); g.update({q: 'w' for q in o})
            sc.put(Cell(g, True), a, b - 2, shadow=False, z=b + .1)
            if t - t0 == 9: s.me.spray.crown(a, b, 4, 1.1, 1.2)
        s.B = [q for q in s.B if t - q[2] < 9 and F.amt > .3]
class Wall:
    """the ring: one closed low wall of melt all round him to its full width, its crest leaning out; then holes open in it, it sinks and runs out in toes"""
    def __init__(s, c, x, y, far=50, n=10, seed=3, high=11): s.__dict__.update(c=c, x=x, y=y, far=far, n=n, seed=seed, high=high, t0=c.t); c.each.append(s.draw)
    def at(s): return s.far * EASE['out'](min(1, (s.c.t - s.t0 + 1) / s.n))
    def draw(s, sc, t):
        a = t - s.t0; N = 18
        if a > s.n + N: return False
        k = max(0, a - s.n) / N; R = s.at(); w = fl(R * 1.1 + 18); h = fl(R * .56 + 14); y0 = fl(s.y); X, Y = np.meshgrid(np.arange(-w, w + 1), np.arange(-h, h + 1)); r = np.hypot(X, Y * 2.) + .01; u, v = X / r, Y * 2 / r; n1 = nz(u * 2.2 + 9 + s.seed, v * 2.2 + 5); n2 = nz(u * 5.5 + 20 + s.seed, v * 5.5 + 11); n3 = nz(X * .3 + s.seed, Y * .55 + 3); T = (5.5 + 3 * n1 + 2 * n2) * min(1, .5 + a / 5) * (1 - .45 * k)
        dd = r - R * (.93 + .16 * n1); toe = 9 * k ** .6 * np.clip(n2 - .45, 0, 1) * 2; e = np.clip((dd + T) / (2 * T + toe), 0, 1); D = np.minimum(dd + T, T + toe - dd) + (n3 - .5) * 2.4
        hole = np.where(k > 0, (n2 * .62 + n3 * .38) - (.2 + .75 * k), 1); on = (D > 0) & (hole > 0); p = np.clip(e / .6, 0, 1) ** 1.3; lift = s.high * p * (.35 + .5 * n1 + .5 * n2) * min(1, .3 + a / 5) * (1 - k ** 1.4) * np.clip(hole * 9, 0, 1) * on; z = e * .85 + .75 * (n3 - .5) - .85 * k + .25 * (n2 - .5)
        g = np.where(on, np.where(z > .7, 's', np.where(z > .45, 'o', np.where(z > .2, 'r', np.where(z > -.05, 'w', 'k')))), ' '); X0, Y0 = X + fl(s.x), Y + y0; burnt = (~on) & (D > -3) & (n3 > .42 + .55 * max(0, k - .4) / .6); sc.flat(Cell(cells(np.where(burnt, np.where(D > -1.4, 'w', 'g'), ' '), X0, Y0)), 0, 0)
        back, fore = {}, {}; x0, yy = int(X0[0, 0]), int(Y0[0, 0]); fold = nz(X * .21 + s.seed + 3, Y * .1 + 2) * .6 + nz(X * .5 + s.seed, Y * .1 + 7) * .4      # its near face: heavy folds from the lip to the foot, dark and torn below
        for j, i in zip(*np.nonzero(on)):
            y = int(yy + j); l = float(lift[j, i]); x = int(x0 + i); top = fl(y - l + .5); out = back if y < s.y else fore; out[x, top] = g[j, i]; f0 = float(fold[j, i])
            if y < s.y:
                for b in range(top + 1, y + 1): out[x, b] = g[j, i]
                continue
            for b in range(top + 1, y + 1): q = (b - top) / max(3., l); m = f0 * 1.15 + .42 * (1 - q) - .62 * k - .12; out[x, b] = 'o' if b == top + 1 and m > .2 else 's' if m > .8 else 'o' if m > .58 else 'r' if m > .3 else 'w' if m > .14 and b < y else 'k'
        for d, z_ in ((back, -4), (fore, .5)):
            for (x, b) in [q for q in d if (q[0], q[1] - 1) not in d and noise2(q[0] // 3, 1, s.seed) > .25 + k]: d[x, b] = 's'
            d and sc.put(Cell({(x, b - y0): v for (x, b), v in d.items()}, True), 0, y0, shadow=False, z=z_)
        for i in range(8): q = i * math.tau / 8; k < .8 and glow(sc, s.x + math.cos(q) * R, s.y + math.sin(q) * R * .5, 15, 1 - k, i, s.c)
class Flag:
    """3: a torn flag of the sheet: long, flat, it hangs from its upper edge in heavy folds; it turns over the top and comes down lying, its rags last"""
    def __init__(s, c, me, far, n, high, l, seed, lands): s.__dict__.update(c=c, me=me, far=far, n=n, high=high, l=l, seed=seed, lands=lands, t0=c.t, x=me.x, y=me.y, f=me.f); c.each.append(s.draw)
    def at(s, a): u = min(1, a / s.n); return s.x + s.f * lerp(max(43, s.far * .6 + 12), s.far, u ** .8), 38 * (1 - u) + 4 * s.high * u * (1 - u)
    def draw(s, sc, t):
        a = t - s.t0; u = a / s.n
        if a == s.n: s.lands(s.at(a)[0], s.y, s.l)
        if a > s.n: return False
        x, z = s.at(a); fall = max(0, u - .45) / .55; tilt = lerp(-.62, .2, EASE['both'](min(1, u * 1.5))) + .12 * math.sin(t * .45 + s.seed); l = s.l * min(1, .55 + a / 7); ca, sa = math.cos(tilt), math.sin(tilt); px = {}; m = fl(l * 1.5); hang = (1 - .55 * fall ** 2)
        for i in range(m + 1):
            q = i / m; o = (q - .5) * l; sag = 3.4 * (1 - (2 * q - 1) ** 2) * (1 - 2.0 * fall); wv = 1.7 * math.sin(q * 5.5 + t * .5 + s.seed); tx, ty = o * ca, o * sa + sag + wv; rag = float(nz(np.array(q * 6.5 + s.seed * 3), np.array(1.))); fine = float(nz(np.array(q * 19 + s.seed), np.array(5.))); h = (6.5 + 15 * max(0, rag - .2) + 5 * (fine - .5)) * hang * min(1, 3.2 * q + .25, 3.2 * (1 - q) + .35)
            for j in range(max(1, fl(h)) + 1):
                v = j / max(1, h); fold = float(nz(np.array(q * 7 + .5 * v + s.seed), np.array(v * .7 + t * .06))); hole = float(nz(np.array(q * 9 + s.seed * 2), np.array(v * 2.4 + 9)))
                if hole > .84 and .25 < v < .9: continue
                w = 2.4 * v * math.sin(t * .4 + q * 4 + s.seed) - s.f * 3 * v * (1 - fall); zed = fold + .22 * (1 - v) - .16; px[fl(tx + w), fl(ty + j)] = 'w' if zed < .22 else 'r' if zed < .4 else 'o' if zed < .64 else 's'
        rim = [p for p in px if any((p[0] + i, p[1] + j) not in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        for p in rim: px[p] = 's' if (p[0], p[1] - 1) not in px and (p[0], p[1] + 1) in px else 'k' if (p[0], p[1] + 1) not in px else 'r'
        sc.put(Cell({(p[0] * s.f, p[1]): v for p, v in px.items()}, True), fl(x), fl(s.y), lift=z, shadow=False, z=2); w = l * (.25 + .28 * u)
        sc.flat(Cell({(i, j): 'g' for i in range(-fl(w), fl(w) + 1) for j in range(-2, 3) if (i / w) ** 2 + (j / 2.6) ** 2 < 1 and noise2(i // 3, j, s.seed) > .15}), fl(x), fl(s.y))
        if u > .5 and a % 4 == s.seed % 4 and px: q = s.c.t % len(px); p = sorted(px)[q]; s.me.spray.add(x + s.f * p[0], s.y + 1, max(2, z - p[1]), 1.1, 0, 0, 0, 1)
def low_(p, sc):                                    # a wreck that lies sinks into the turf, its foot first
    if p.lie <= p.deep or not p.down: return Piece_draw(p, sc)
    k = (p.lie - p.deep) / 12
    if k >= 1: return
    r = int(max(0, p.t - p.lie - p.wait) * p.spin) % 4; px = {((x, y), (-y, x), (-x, -y), (y, -x))[r]: c for (x, y), c in p.px.items()}; m = max(y for _, y in px); h = m - min(y for _, y in px) + 1; d = fl(k * h); px = {(x, y - m + d): c for (x, y), c in px.items() if y - m + d <= 0}
    if px: X = [x for x, y in px if y > -2] or [0]; [px.setdefault((x, 1), 'g') for x in range(min(X) - 1, max(X) + 2)]; sc.put(Cell(px), p.x, p.y, shadow=False, z=p.z)
def Piece_draw(p, sc): r = p.rest; p.rest = 999; type(p).draw(p, sc); p.rest = r
def sinks(c):                                       # no wreck blinks out: it lies a moment, then it is under in 12 frames
    def f(sc, t):
        for i, p in enumerate(c.pieces):
            if not hasattr(p, 'deep'): p.deep = (i * 3) % 4; p.draw = types.MethodType(low_, p); p.bounce = 0; p.g = .36
            p.rest = p.deep + 12
    c.each.append(f)
def outfilm(c, g, n=360):                           # as magma_play.film, but nobody is taken out of the view: they walk out, the wrecks sink, then it begins again
    end = []
    def whole():
        yield from g; me = c.me; leave(c, 4.5); [fade(q.__self__, 10) for q in c.each if isinstance(getattr(q, '__self__', None), Pool) and q.__self__.P]; 
        for _ in range(70):
            if not any(not f.hidden and -12 < f.x < 212 for f in c.foes) and not any(p.lie < getattr(p, 'deep', 3) + 11 and 0 < p.x < 200 and p.y < 114 for p in c.pieces): break
            yield
        c.me.drip.P.clear(); c.pieces.clear(); [setattr(f, 'hidden', True) for f in c.foes]
        while any(isinstance(getattr(q, '__self__', None), Pool) and q.__self__.P for q in c.each) and n: yield
        me.i = 40 * len(arena.gait.moves("idle", me.level)) - 8; H = me.hair; H and setattr(H, 'off', -(len(c.sc.frames) + 9) * 85 / H.turn_); yield from me.stand(8); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
from arena import leave, emptied
def paces(f, x0, x1, y, v=.7):                      # he who is spared walks to and fro beside it
    f.to_ = x1
    def way():
        if abs(f.x - f.to_) < 4: f.to_ = x0 if f.to_ == x1 else x1
        return f.to_, y
    f.speed = v; f.way = way
if __name__ == '__main__':                          # the head alone, turning, 1 2 3
    from PIL import Image
    import arena
    o = Image.new('RGB', (5 * 48 * 6, 3 * 30 * 6), (140, 196, 76)); pal = arena.RGB
    for j in range(3):
        for i, q in enumerate((-.8, -.4, 0, .4, .8)):
            for (a, b), v in brow(q, j + 1, 0).items():
                if b <= 0: c_ = pal[v]; [o.putpixel(((i * 48 + 24 + a) * 6 + u, (j * 30 + 28 + b) * 6 + w), tuple(c_)) for u in range(6) for w in range(6)]
    o.save('agent/scratch/dragon/weapons/pour/cur.png')
