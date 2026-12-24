# oldest.py: the Oldest as a weapon of its own, three new looks (page 2, the user 2026-12-24: "more different than the ring ... graphical ideas! attacks do not change"): a the land itself, b winter, c not seen. what it does is pack.py's, to the frame
import pack, functools, hashlib, os, pickle
from pack import *
A_, D_ = None, None
def body(kind, lv, jaw, pitch, S):                   # the old skull, then what makes it another thing
    B = Body(); pack.elder_(B, lv, jaw, pitch, S); h = beast.model.Head((0, 0, 0), pitch, 0); up = jaw * .5; A = lambda x, f, u: V(*h.at(x * S, f * S, u * S)); D = lambda x, f, u: h.x * x + h.f * f + h.u * u; drop = lambda *n: B.p.__setitem__(slice(None), [p for p in B.p if p[5] not in n]); ext = []
    if kind == 'a':                                  # a brow of rock, a blunt snout of sod, stones for teeth, roots for a beard
        drop('ear', 'tooth', 'tongue', 'brow'); B.ell(A(0, -1.2, 1.2 + up * .3), (2.9 * S, 3.0 * S, 2.3 * S), 'face', 'h', S, pitch=pitch); B.ell(A(0, 4.3, .5 + up * 1.6), (1.7 * S, 1.6 * S, 1.2 * S), 'face', 'h', .8 * S)
        for s in (-1, 1):
            B.cap(A(s * .5, 2.5, 1.5 + up * .5), A(s * 2.3, .7, 1.5 + up * .3), .75 * S, .6 * S, 'rock', 'h', .2 * S)
            for f, l, r in ((5.2, 1.9, .55), (3.9, 1.2, .5), (2.7, 1.5, .5)): p = A(s * (.75 + (5 - f) * .15), f, -.8 + up * (.75 + f * .2)); B.cap(p, p + D(0, -.05, -1) * l * S, r * S, r * .6 * S, 'stone', 't')
            J = lambda x, f, u: (lambda a: A(x, .6 + (f - .6) * math.cos(a) + u * math.sin(a), -1.0 - (f - .6) * math.sin(a) + u * math.cos(a)))(math.radians(8 + 52 * jaw))
            for f, l in ((4.1, 1.5), (3.0, 1.0)): p = J(s * .7, f, .2); B.cap(p, p + (J(0, f, 1) - J(0, f, 0)) / S * l * S, .5 * S, .3 * S, 'stone', 't')
            for k, f in enumerate((3.8, 2.4, 1.0)): p = J(s * .6, f, -.8); B.tuft(p, D(s * .2, -.3, -1), (1.6 + .5 * (k % 2)) * S, .35 * S, 'root', 'j')
        ext = [A(x, f, 3.3 + up * .3 - abs(x) * .25) for x, f in ((0, .2), (1.2, -1.6), (-1.3, -2.2), (.3, -4.2), (-.9, -6.0), (1.1, -6.8))]
    if kind == 'b':                                  # a bare skull with the hide hanging behind it, teeth as long as antlers, no ears left but one torn
        drop('ear', 'tooth', 'tongue', 'brow'); B.cap(A(0, 1.2, .9 + up), A(0, 5.4, .25 + up * 1.7), .95 * S, .6 * S, 'bone', 'h', .3 * S)
        for s in (-1, 1):
            B.cap(A(s * 1.0, 2.4, 1.1 + up * .4), A(s * 2.2, .5, .7 + up * .2), .42 * S, .6 * S, 'bone', 'h', .1).cap(A(s * 2.1, .4, .2), A(s * 1.6, 2.6, -.8 + up * .5), .4 * S, .3 * S, 'bone', 'h', .1)
            for f, l, r in ((5.2, 3.8 + .5 * lv, .42), (4.1, 1.8, .3), (3.1, 2.3, .3), (2.2, 1.2, .26)): p = A(s * (.62 + (5 - f) * .14), f, -.9 + up * (.75 + f * .2)); q = p + D(s * .1, .25, -1) * l * .6 * S; B.cap(p, q, r * S, r * .8 * S, 'tooth', 't').cap(q, q + D(0, -.35, -1) * l * .4 * S, r * .8 * S, .08 * S, 'tooth', 't')
            J = lambda x, f, u: (lambda a: A(x, .6 + (f - .6) * math.cos(a) + u * math.sin(a), -1.0 - (f - .6) * math.sin(a) + u * math.cos(a)))(math.radians(8 + 52 * jaw)); p = J(s * .75, 4.3, .2); n = (J(0, 4, 1) - J(0, 4, 0)) / S; B.cap(p, p + (n + D(s * .5, .5, 0)) * (1.6 + .5 * lv) * S, .4 * S, .08 * S, 'tooth', 't')
            if lv > 1 or s > 0: B.tuft(A(s * 1.5, -1.2, 1.5), D(s * .9, -.8, .5), 2.6 * S, .6 * S, 'mane', 'h', .3 * S)
        for k in range(3 + lv):                      # ice hangs off it, and stands up along its neck
            f = -1.6 - k * 1.25
            for s in (-1, 1): p = A(s * 1.0, f, 1.8 - k * .1); B.cap(p, p + D(s * .25, -.75, 1) * (1.5 + .55 * lv - .2 * k) * S, .42 * S, .06 * S, 'ice', 'i')
    return B, ext
LOOKS = {'a': {1: dict(face='kwwug', muz='kwuu', jaw='kwwu', rock='nbby', stone='nbyy', root='wwu', mane='kwwug', nose='kn', maw='kkw', tongue='kw'), 2: dict(face='kwwugg', muz='kwwu', jaw='kwwu', rock='nbyy', stone='nbyW', root='kwu', mane='kwwugg', nose='kn', maw='kkw', tongue='kw'), 3: dict(face='kkwwugg', muz='kkwwu', jaw='kkww', rock='nnbyy', stone='nbyWW', root='kwu', mane='kkwwugg', nose='kn', maw='krr', tongue='kw')},
         'b': {1: dict(face='nbby', muz='nbyy', jaw='nby', bone='byyW', mane='nbby', nose='kk', maw='kkn', tooth='yWW', ice='byW'), 2: dict(face='nbyyW', muz='byyW', jaw='nby', bone='byWW', mane='nbyWW', nose='kk', maw='kkn', tooth='yWW', ice='byW'), 3: dict(face='nbyWW', muz='byWW', jaw='nbyW', bone='yWWW', mane='nbyyWW', nose='kk', maw='knp', tooth='yWW', ice='bbyW')}}
LOOKS['c'] = {l: {**{n: 'bb' for n in ('face', 'muz', 'jaw', 'brow', 'ear', 'mane', 'nose')}, 'maw': ('kw', 'kwr', 'kwr')[l - 1], 'tongue': 'wrr', 'tooth': 'yWW'} for l in (1, 2, 3)}      # b: hide, not seen
SIZE_ = {'a': (3.0, 3.8, 4.7), 'b': (2.7, 3.4, 4.2), 'c': (2.7, 3.4, 4.4)}
def drawn_(kind, lv, yaw, jaw, pitch, big):
    S = SIZE_[kind][lv - 1] * big / 100; B, ext = body(kind, lv, jaw / 4, pitch, S); px, dep = paint3(B, yaw, LOOKS[kind][lv], .5 if kind != 'b' else .35); at = lambda p: beast.screen(p, yaw); fl = lambda p: tuple(math.floor(q) for q in at(p)[:2]); eyes = []
    for e in B.eyes:
        x, y, z = at(e); x, y = math.floor(x), math.floor(y)
        if dep.get((x, y), -99) > z + 2.0 * S: continue
        w = max(1, round(S * (.8 if kind != 'b' else .95))); eyes.append((x, y))
        for q in range(-w, w + 1):
            for r in range(-1 - (kind == 'b' and lv > 1), 2 if S > 2 else 1):
                if abs(q) < w or r == 0: px[x + q, y + r] = 'k'
        lit = {'a': 'sW', 'b': 'bW', 'c': 'sW'}[kind]; px[x, y] = lit[1]; px[x + 1, y] = lit[0]; px[x - 1, y] = lit[0] if lv > 1 else 'k'
    return px, eyes, fl(B.nose), fl(B.grip), [fl(p) for p in ext]
MARK = hashlib.md5(open(__file__, 'rb').read().split(b'def picture')[0]).hexdigest()[:8]
@functools.lru_cache(maxsize=None)
def picture(kind, lv, yaw, jaw, pitch, big):
    f = f'{pack.HOLD}/old{kind}_{lv}_{yaw}_{jaw}_{pitch}_{big}_{MARK}.pkl'
    if os.path.exists(f):
        try: return pickle.load(open(f, 'rb'))
        except Exception: pass
    o = drawn_(kind, lv, yaw, jaw, pitch, big); g = f'{f}.{os.getpid()}'; pickle.dump(o, open(g, 'wb')); os.replace(g, f); return o
def tree_(x, y, n, sway, lv, seed):                  # a small bare birch or thorn that stands on it, bent by how it moves
    px = {}; tone = 'Wyk' if lv < 3 else 'yWk'; X = x
    for i in range(n):
        X = x + sway * (i / n) ** 2 * 4; q = (round(X), y - i); px[q] = tone[2] if (i * 7 + seed) % 5 == 0 else tone[i % 7 == 3]
        if i > n * .35 and i % 3 == seed % 3:
            s = 1 if (i + seed) % 2 else -1
            for k in range(1, 2 + round((n - i) * .45)): px[round(X) + s * k, y - i - round(k * .8)] = 'w' if k > 1 else 'y'
        if i > n * .6 and lv > 1: [px.setdefault((round(X) + a, y - i + b), c_) for a, b, c_ in (((-2, 0, 'g'), (2, -1, 'l'), (-1, -2, 'g'), (1, 1, 'g')) if (i + seed) % 2 else ((1, -2, 'l'), (-3, 1, 'g')))]
    return ink(px)
def skin_a(s, px, u, eyes):                          # grass stands on its back, trees on its brow
    lv = s.lv; q = picture('a', lv, *key_(s)); t = s.c.t; tops = {}
    for (x, y), c in px.items():
        if c == 'k' and (x, y - 1) not in px and (x, y + 1) in px and px[x, y + 1] in 'gul': tops[x] = min(y, tops.get(x, 99))
    for x, y in tops.items():
        w = round(s.x) + x; n = 1 + round((1.2 + lv * .7) * noise2(x + 40, 3, 7))
        for i in range(n): px.setdefault((x + round(math.sin(t * .13 + x * .7) * i * .4 - s.v * s.f * i * .3), y - i), 'g' if i < n - 1 else 'l')
    for k, (x, y) in enumerate(q[4][:(1, 3, 6)[lv - 1]]):
        if (x, y - u + 3) in px or (x, y - u + 5) in px: sway = -s.v * s.f * .4 - s.pitch * .02 * s.f + .3 * math.sin(t * .1 + k); px.update({p: c for p, c in tree_(x, y - u + 2, (9, 12, 16)[lv - 1] - k % 3 * 2, sway, lv, k * 3 + 1).items() if p not in px or p[1] < y - u + 1})
    if t % (9 - 2 * lv) == 0 and s.up > 2: s.c.bit(s.x + random.uniform(-14, 14), s.y + 1, max(1, s.up * .5), 0, 0, 0, .2, 26, 'uwk', shape='flake', rest=12, glow=False)
    return px
def skin_b(s, px, u, eyes):                          # frost where it lies, breath that falls, snow off its hide
    t = s.c.t; lv = s.lv; w = s.wide
    for x in range(-w - 8, w + 9):
        for y in range(-4, 6):
            e = math.hypot(x / (w + 7), y / 5) + (soft(x + round(s.x), y * 2, 6) - .5) * .8
            if e < .9 and noise2(x + round(s.x), y, 3) > .35 + e * .3: px.setdefault((x, y), 'W' if noise2(x + round(s.x), y, 8) > .6 else 'y')
    if t % (8 - 2 * lv) == 0: s.c.bit(s.x + random.uniform(-w, w), s.y + 2, max(3, s.up + random.uniform(0, 12)), random.uniform(-.5, .2), 0, 0, .012, 34, 'WWyb', shape='dot' if lv < 3 else 'flake', sway=.5, rest=8, glow=False)
    return px
def skin_c(s, px, u, eyes):                          # not there: the grass bends round it, dust and leaves on its hide give away a rim; teeth, throat and eyes are all one sees
    t = s.c.t; lv = s.lv; out = {}; near_ = {(a + e, b - u + g) for a, b in eyes for e in range(-2, 3) for g in (-1, 0, 1)}; X0 = round(s.x)
    hide = lambda x, y: px.get((x, y)) == 'b' or px.get((x, y)) == 'k' and not any(px.get((x + a, y + b)) in ('W', 'r', 'w', 'y') for a, b in beast.N8)
    for (x, y), c in px.items():
        if (x, y) in near_ or not hide(x, y): out[x, y] = c; continue
        top = (x, y - 1) not in px or (x - 1, y - 1) not in px; edge = top or any((x + a, y + b) not in px for a, b in beast.N4); m = soft(x * .7 + 50, y * .7 + 20, 5); z = soft(x * .5 + y * .42 + 30, y * .62 - x * .3 + 60, 21)
        if edge and m > .3 - .06 * lv: out[x, y] = 'W' if top and m > .42 else 'y'; (top and lv > 1 and m > .6) and out.setdefault((x, y + 1), 'y')      # dew and dust lie on it: a torn pale rim
        elif z > (.8, .74, .7)[lv - 1]: out[x, y] = 'wur'[lv - 1] if soft(x + 9, y + 9, 3) > .5 else 'uwu'[lv - 1]      # leaves and mud that stuck to it
        elif (X0 + x) % 4 == 0 and noise2(X0 + x, (y + t // 4) // 3, 6) > .45: out[x, y] = 'g'      # the grass behind it, bent
    w = s.wide
    for x in range(-w - 6, w + 7):
        for y in range(-5, 6):
            e = math.hypot(x / (w + 4), y / 4.6)
            if e < 1 and (X0 + x) % 3 != 0 and y % 2 == 0: out.setdefault((x, y), 'g')
    if t % 4 == 0 and s.jaw < .9:
        a = random.choice((-1, 1)); s.c.bit(s.x + a * random.uniform(4, w), s.y + 2, max(2, s.up + random.uniform(-6, 16)), -.5 * s.f, 0, .1, .02, 26, 'gluw', shape='leaf', sway=.6, rest=10, glow=False)
    return out
def key_(s): return s.yaw if s.yaw is not None else 90 if s.f > 0 else 270, round(s.jaw * 4), round(s.pitch / 5) * 5, round(s.big / 5) * 5
KIND = {'a': dict(NECK={1: 'kwwu', 2: 'kwwu', 3: 'kkwu'}, SKIN=skin_a, GLOOM=('w', 'u')), 'b': dict(NECK={1: 'nbby', 2: 'nbyW', 3: 'nbyW'}, SKIN=skin_b, GLOOM=('W', 'y')), 'c': dict(NECK={1: 'kkkk', 2: 'kkkk', 3: 'kkkk'}, SKIN=skin_c, GLOOM=('l', 'g'))}
def as_(kind, fn):
    def go(l):
        for n, v in KIND[kind].items(): setattr(pack, n, v)
        pack.elder = lambda lv, yaw, jaw=0, pitch=0, big=100: picture(kind, lv, yaw, round(jaw * 4), round(pitch / 5) * 5, round(big / 5) * 5)[:4]
        return fn(l)
    return go
def there(l):                                        # it alone, coming out of the grass as he calls it nearer
    c, me, e = pack.alone(l, 118, 64, 0, 52)
    def g():
        yield from me.stand(16)
        for n in (1, 2, 3): e.near = n; yield from me.stand(20)
        yield from me.go(-0.1, 0) if False else wait(1); e.free = False; yield from e.to(6, up=e.up + 8, jaw=1, pitch=-14); yield from wait(10); yield from e.to(3, jaw=.1, pitch=8, up=e.up - 6, how='into'); c.jolt = 3; e.free = True; e.near = 1; yield from wait(18); e.near = 0; yield from me.stand(24)
    return pack.film(c, g())
SCENES = {f'{k}_{n}': as_(k, f) for k in 'abc' for n, f in (('there', there), ('light', pack.c_light), ('heavy', pack.c_heavy), ('fight', pack.c_fight))}; LEVELS = {f'{k}_fight': (3,) for k in 'abc'}
if __name__ == '__main__':
    from PIL import Image
    from multiprocessing import get_context
    import stage; RG = {v: k for k, v in stage.BACK.items()}
    def one(j):
        k, l, (jaw, near) = j; as_(k, lambda l: 0)(l); c, me, e = pack.alone(l, 200, 80, near, 60); e.jaw = jaw; e.up = (6, 12)[near > 0] * (.7 + .3 * l); e.pitch = -8 * jaw; e.near = near; c.sc._open() if hasattr(c.sc, '_open') else None; got = {}
        class S_:
            def flat(s, cell, x, y): [got.setdefault((round(x) + a, round(y) + b), v) for (a, b), v in cell.px.items()]
            def put(s, cell, x, y, **q): got.update({(round(x) + a, round(y) + b): v for (a, b), v in cell.px.items()})
        for _ in range(3): c.t += 1; e.draw(S_())
        im = Image.new('RGB', (112, 88), (138, 197, 76)); [im.putpixel((x - 60 + 50, y - 76 + 72), RG[v][:3]) for (x, y), v in got.items() if 0 <= x - 10 < 112 and 0 <= y - 4 < 88]; return im
    J = [(k, l, q) for k in 'abc' for q in ((.25, 0), (1, 3)) for l in (1, 2, 3)]
    with get_context('fork').Pool(12) as p: I = p.map(one, J)
    o = Image.new('RGB', (6 * 113, 3 * 89), (255, 0, 255)); [o.paste(i, (j % 6 * 113, j // 6 * 89)) for j, i in enumerate(I)]; o.resize((o.width * 2, o.height * 2), 0).save(os.path.join(ROOT, 'agent/scratch/wolf/now.png'))
