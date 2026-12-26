# morph.py: the man becomes the alien and is a man again, three ways (page 2026-12-26-alien-star-ring): night, reach, glass; python3 build.py morph [regex]
# every way works from two still pictures, the man's frame and the body the weapon brings, so it holds for all seven; the clip's three "levels" are three bodies
import moves, arms3, plumb3, scale, keys
from scene import *
from scene import stage
from show import *
from kit import RGB
import heapq
OF = {1: (arms3, 'arms', (0, 12), 'rrwHs'), 2: (plumb3, 'apart_arms', (0, 12), 'bynp'), 3: (scale, 'arms', (0, 12), 'nbngk')}
EYE = {1: 's', 2: 'W', 3: 'o'}
W, H, X, Y = 112, 76, 54, 62
IN, STAY, BACK = 46, 18, 30                          # frames: into him at most, as the alien, back at most
@functools.lru_cache(maxsize=None)
def men():                                          # the player's own frames, facing right, feet on 0, his middle on 0
    names = [l.split() for l in open(ROOT + '/assets/player/bodies.txt')]; im = Image.open(ROOT + '/assets/player/level_3.png').convert('RGBA'); let = {v: k for k, v in RGB.items() if k != '.'}; out = {}
    def cut(at): cx, cy = map(int, at.split(',')); return im.crop((cx * 48, cy * 32, cx * 48 + 48, cy * 32 + 32))
    rows = {(w[0], int(w[2])): w[4] for w in names if w[1] == 'right'}; x0, _, x1, y1 = cut(rows['idle', 0]).getbbox(); mid = (x0 + x1 - 1) // 2
    for key, at in rows.items():
        if key[0] in ('idle', 'lift', 'hurt', 'held', 'roll', 'turn', 'glowy_catch', 'boulderhead_drop', 'throw'): c = cut(at); out[key] = Cell({(x - mid, y - y1 + 1): let[c.getpixel((x, y))[:3]] for x in range(48) for y in range(32) if c.getpixel((x, y))[3]})
    return out
def man(n, i=0): return men()[n, i]
@functools.lru_cache(maxsize=None)
def beings(kind):                                   # the picked body as he stands: all that is put within his reach, a frame each, flattened
    m, name, (a, b), _ = OF[kind]; S = stage.Scene; put = S.put; log = []; was = S.frame
    def frame(s): log.append([]); return was(s)
    def seen(s, cell, x, y, lift=0, shadow=True, z=0, **k): log and log[-1].append((round(y) + 0, z, len(log[-1]), cell, x, y, lift)); return put(s, cell, x, y, lift=lift, shadow=shadow, z=z, **k)
    S.put, S.frame = seen, frame
    try: m.SCENES[name](1)
    finally: S.put, S.frame = put, was
    out = []
    for f in log[a:b]:
        px = {}; mx, my = OFF[kind]
        for y0, z, i, cell, x, y, lift in sorted(f, key=lambda q: q[:3]): px.update({(round(x + dx - mx), round(y + dy - lift - my)): c for (dx, dy), c in cell.px.items() if abs(x + dx - mx) < 26 and abs(y - my) < 14})
        out.append(Cell(px))
    return out
OFF = {1: (70, 72), 2: (52, 72), 3: (50, 72)}
def being(kind, t): b = beings(kind); return b[t % len(b)]
def far(px, seeds):                                 # how far each px of a body lies from the seeds, through the body
    d = {q: 0 for q in seeds if q in px} or {min(px, key=lambda p: math.dist(p, next(iter(seeds)))): 0}; Q = [(0, q) for q in d]
    while Q:
        n, (x, y) = heapq.heappop(Q)
        if n > d[x, y]: continue
        for a, b, w in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.41), (-1, -1, 1.41), (1, -1, 1.41), (-1, 1, 1.41)):
            q = x + a, y + b
            if q in px and n + w < d.get(q, 1e9): d[q] = n + w; heapq.heappush(Q, (n + w, q))
    top = max(d.values()); return {q: d.get(q, top) for q in px}
def eyes(kind, c):
    top = min(y for _, y in c.px); e = {1: [(3, top + 7)], 3: [(9, top + 7)]}.get(kind)
    if kind == 2: e = [(4, top + 6), (7, top + 6)]
    return e or [(3, top + 6), (6, top + 6)]
class Him(Act):                                     # one picture at a time, whatever way it is made; .cell_ px, .flat_ px on the grass
    def __init__(s, c, kind): super().__init__(c, {}, X, Y, 'right'); s.kind = kind; s.px = man('idle').px; s.lit = False; s.ground = {}; s.shade = 8; s.dx = 0; s.front = []; s.solid = False; c.acts.append(s); c.me = s; s.calm = None
    def tick(s): pass
    def stand(s, who, n):
        for i in range(n): s.px = (man('idle', s.c.t // 16 % 2) if who == 'man' else being(s.kind, s.c.t // 1)).px; s.lit = False; yield
    def draw(s, sc):
        if s.shade: sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / s.shade) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), X + s.dx, Y)
        if s.ground: sc.flat(Cell(s.ground, True), X, Y)
        if s.px: sc.put(Cell(s.px, s.lit), X + s.dx, Y, shadow=False)
        for g in s.front: g(sc)
def film(kind, script):
    c = Stage(W, H, seed=9); me = Him(c, kind)
    def go():
        yield from me.stand('man', 6); keys.say('the morph key'); a = c.t; yield from script(c, me, kind); print(f'in {c.t - a}', end=' '); yield from me.stand('it', STAY); keys.say('once more'); a = c.t
        yield from BACKS[script](c, me, kind); print(f'back {c.t - a}', end=' '); yield from me.stand('man', 12)
    return c.film(go(), n=LEN[script])
def glint(sc, x, y, up, r):                         # the star of the ring: four thin points
    px = {(0, 0): 'W'}
    for i in range(1, r + 1): t = 'W' if i < r * .6 else 's' if i < r else 'y'; px.update({(i, 0): t, (-i, 0): t, (0, i): t, (0, -i): t})
    if r > 3: px.update({(1, 1): 's', (-1, 1): 's', (1, -1): 's', (-1, -1): 's'})
    sc.over(Cell(px, True), x, y - up)
def hand_of(c, up=False): q = [p for p, v in c.px.items() if v in 'oes' and p[1] > -14] or list(c.px); return min(q, key=lambda p: p[1] - p[0]) if up else max(q, key=lambda p: p[0] * 2 + p[1])
# ---- a: The Night In Him. his inside is a hole to a sky that stands still while he moves; the hole changes its shape, two eyes open in it, colour comes back over it
def sky(x, y, t):                                   # by place, never by him: stars that stand still
    v = noise2(x, y, 7); cloud = soft(x / 2.2 + 50, y / 1.7, 3)
    if v > .955: return 'W' if v > .985 or (t // 5 + x) % 7 else 'y'
    if v > .93: return 'b' if (t // 7 + y) % 5 else 'i'
    return 'p' if cloud > .82 else 'n' if cloud > .42 else 'k'
def rim(px): return {q for q in px if any((q[0] + a, q[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
def nightly(px, t, edge='y'):                       # a body as a window: ink round it, a thin cold light on its upper left
    r = rim(px); out = {}
    for (x, y) in px: out[x, y] = ('k' if (x - 1, y) in px and (x, y - 1) in px else edge) if (x, y) in r else sky(x + X, y + Y, t)
    return ink(out)
def pool(r, t): return {(x, y): 'W' if noise2(x + X, y + Y, 9) > .97 else 'k' if math.hypot(x / r, y / (r * .36)) < .86 else 'n' for x in range(-round(r) - 1, round(r) + 2) for y in range(-8, 9) if r > .5 and math.hypot(x / r, y / (r * .36)) <= 1 + .12 * math.sin(x * 1.3 + t * .4)}
def spread(px, d, r, t, seed=1): return {q for q in px if d[q] + (soft(q[0], q[1], seed) - .5) * 7 < r}
def gaze(px, E, i):                                 # two eyes in the dark: no star near them, a slit, then wide
    out = {}
    for x, y in E:
        out.update({(x + a, y + b): 'k' for a in range(-4, 5) for b in range(-3, 4) if (x + a, y + b) in px and (x + a, y + b) not in rim(px)}); 
    for x, y in E: out.update({q: 'W' for q in ((x, y), (x + 1, y))[:1 + (i > 0)]}); i > 1 and out.update({(x, y - 1): 's', (x + 1, y - 1): 's'})
    return {q: v for q, v in out.items() if q in px}
def night(c, me, kind):
    up = man('throw', 0); h = hand_of(up, True); star = [0]; me.front.append(lambda sc: star[0] and glint(sc, X + h[0], Y, -h[1], star[0]))
    for i in range(4): me.px = man('lift', 0).px; yield
    d = far(up.px, [h])
    for i in range(12):                             # the light goes out of him, from the ring on
        star[0] = (1, 2, 4, 6, 5, 4, 3, 3, 2, 2, 1, 1)[i]; r = -3 + 46 * EASE['into'](i / 11) + i * 1.2; dark = spread(up.px, d, r, c.t); fringe = spread(up.px, d, r + 3, c.t) - dark; whole = nightly(up.px, c.t); me.lit = False
        me.px = {q: whole[q] if q in dark else 'W' if q in fringe and v != 'k' else v for q, v in up.px.items()}; me.ground = pool(max(0, i - 5) * 1.6, c.t) if i > 5 else {}; me.shade = 8
        if i > 3: c.rise_('soul', X, Y, -h[1], 1, 4, .8, 14)
        yield
    star[0] = 0; new = being(kind, 0); mid = [(0, -10)]; dm, da = far(up.px, mid), far(new.px, mid); tm, ta = max(dm.values()), max(da.values())
    for i in range(3): me.px = nightly(up.px, c.t, 'i'); me.lit = True; me.ground = pool(11 + i, c.t); yield
    for i in range(11):                             # the hole takes another shape: what was his runs in, what is its own runs out, too far, and back
        k = i / 10; rm = tm * (1 - EASE['into'](min(1, k * 1.7))) + 3; ra = 3 + ta * 1.02 * EASE['out'](max(0, k * 1.35 - .3)); shape_ = {q for q in up.px if dm[q] <= rm and k < .62} | {q for q in new.px if da[q] <= ra} | {(x, y) for x in range(-5, 6) for y in range(-16, -4) if (x / 5) ** 2 + ((y + 10) / 6) ** 2 < 1 and k < .8}
        fat = 1.12 if .55 < k < .9 else 1; me.px = nightly({q: 1 for q in shape_} if fat == 1 else squash(Cell({q: 'k' for q in shape_}), fat, 1.04).px, c.t); me.ground = pool(13 + 2 * math.sin(k * 3), c.t); yield
    E = eyes(kind, new)
    for i in range(5): me.px = {**nightly(new.px, c.t), **gaze(new.px, E, i)}; me.ground = pool(13, c.t); yield      # nothing but two eyes
    de = far(new.px, E); te = max(de.values())
    for i in range(9):
        r = -2 + (te + 8) * EASE['both'](i / 8); now = being(kind, i).px; lit_ = spread(new.px, de, r, c.t, 4); fr = spread(new.px, de, r + 3, c.t, 4) - lit_; dark = nightly(new.px, c.t)
        me.px = {q: v if q in lit_ else 'W' if q in fr else dark[q] for q, v in new.px.items()}; me.lit = False; me.ground = pool(13 * (1 - EASE['into'](i / 8)), c.t); yield
    me.ground = {}; c.burst('soul', X, Y, 1, 14, 2.2, lift=1.4, g=.03, life=22, drag=.9); c.burst('turf', X, Y, 0, 10, 1.8, lift=1.1, shape='leaf', rest=12, glow=False); star[0] = 0; me.front.clear()
def night_back(c, me, kind):
    new, m = being(kind, 0), man('throw', 0); h = hand_of(m, True); low = lambda px: {q: -q[1] + abs(q[0]) * .2 for q in px}; dn = low(new.px); tn = max(dn.values())
    for i in range(6): me.ground = pool(5 + 2 * i, c.t); dark = nightly(new.px, c.t); D = spread(new.px, dn, (i + 1) / 6 * (tn + 5), c.t); F = spread(new.px, dn, (i + 1) / 6 * (tn + 5) + 2.5, c.t) - D; me.px = {q: dark[q] if q in D else 'W' if q in F else v for q, v in new.px.items()}; yield
    mid = [(0, -10)]; da, dm = far(new.px, mid), far(m.px, mid); ta, tm = max(da.values()), max(dm.values())
    for i in range(6): k = i / 5; s_ = {q for q in new.px if da[q] <= ta * (1 - EASE['both'](min(1, k * 1.2))) + 2 and k < .9} | {q for q in m.px if dm[q] <= 2 + tm * EASE['out'](k)}; me.px = nightly({q: 1 for q in s_}, c.t); me.lit = True; me.ground = pool(13, c.t); yield
    star = [0]; me.front.append(lambda sc: star[0] and glint(sc, X + h[0], Y, -h[1], star[0])); dh = low(m.px); th = max(dh.values()); me.lit = False
    for i in range(8):                              # the night runs up him and back into the ring
        me.ground = pool(13 * (1 - i / 6) if i < 6 else 0, c.t); up = {q: math.dist(q, h) for q in m.px}; r = max(up.values()) * (1 - EASE['both']((i + 1) / 8)); dark = nightly(m.px, c.t); me.px = {q: dark[q] if up[q] < r else 'W' if up[q] < r + 2.5 and v != 'k' else v for q, v in m.px.items()}; star[0] = (0, 0, 0, 1, 3, 5, 7, 4)[i]; yield
    for i in range(3): star[0] = (3, 2, 1)[i]; me.px = m.px; yield
    me.front.clear(); me.ground = {}
# ---- b: Reached For. the air behind him has a seam; his own limbs come out of it, take him by neck, wrist and ankle, and fetch him in. the ring stays a moment, alone
SX = -13                                            # where the seam hangs, px behind him
def seam(sc, wide, top, low=0, hot=False, t=0):     # a lens stood on its point: nothing in it, its lips torn and pale
    px = {}; hgt = top - low
    if hgt < 1: return
    for y in range(-round(top), -round(low) + 1):
        k = (-y - low) / hgt; w = wide * math.sin(math.pi * min(1, max(0, k))) ** .7 + .8 * (soft(y * 2, t // 2, 5) - .3) * (wide > 1); a = round(w)
        for x in range(-a, a + 1): px[x, y] = 'k' if abs(x) < a - 1 or a < 2 and wide > 1 else ('p' if (x + y + t // 3) % 3 else 'b') if wide > 1 else 'W' if hot else 'n'
        if wide > 1: px[-a - 1, y] = 'W' if hot else 'i'; px[a + 1, y] = 'W' if hot or y % 3 else 'y'
    sc.put(Cell(px, True), X + SX, Y - 1, shadow=False, z=-1)
TONE = {1: ('rrw', 'rww'), 2: ('ybn', 'bnn'), 3: ('bnk', 'nnk')}
def arms_(kind, ends, w=3.4, sag=3, wild=0, t=0, cut=1.0):   # limbs out of the seam to where they hold; px round X, Y
    out = {}
    for j, (r, e) in enumerate(ends):
        e = lerp(r[0], e[0], cut), lerp(r[1], e[1], cut); m = (r[0] + e[0]) / 2 + math.sin(t * .8 + j * 2) * wild, (r[1] + e[1]) / 2 - sag * (1 if j % 2 else -.8) + math.cos(t * .7 + j) * wild
        if math.dist(r, e) > 2: out.update(tentacle([r, m, e], w, 1.3, TONE[kind][j % 2], None, None, edge=False))
    return ink(out)
def clip(px, dx, x0): return {(x, y): v for (x, y), v in px.items() if x + dx > x0}
RING = {(0, -2): 's', (1, -2): 'o', (-1, -2): 'W', (-2, -1): 's', (-2, 0): 's', (-2, 1): 'o', (2, -1): 'o', (2, 0): 'o', (2, 1): 'u', (-1, 2): 'o', (0, 2): 'u', (1, 2): 'u', (0, -4): 'W', (-1, -3): 'i', (0, -3): 'W', (1, -3): 'y'}
def ring_px(turn): w = abs(math.cos(turn)); return ink({(round(x * max(.2, w)), y): v for (x, y), v in RING.items()})
def reach(c, me, kind):
    S = dict(w=0, top=0, low=0, hot=True, ends=[], cut=0, wild=0, ring=None); m = man('idle')
    def under(sc): S['top'] and seam(sc, S['w'], S['top'], S['low'], S['hot'], c.t)
    c.each.insert(0, lambda sc, t: under(sc)); S_all.append(S)
    me.front.append(lambda sc: S['cut'] > .03 and sc.put(Cell(arms_(kind, S['ends'], sag=4, wild=S['wild'], t=c.t, cut=S['cut'])), X, Y + 1, shadow=False, z=2))
    me.front.append(lambda sc: S['ring'] is not None and sc.put(Cell(ring_px(S['ring']), True), X + 6, Y, lift=12, shadow=False, z=3))
    for i in range(6): S['top'] = 38; S['low'] = 38 * (1 - EASE['out']((i + 1) / 6)); yield                                    # a hair of light falls from the top to the grass
    for i in range(4): S['w'] = (1.6, 3, 4.6, 5.4)[i]; S['hot'] = i < 2; me.px = man('turn', 1).px if i > 1 else m.px; c.rise_('soul', X + SX, Y, 14 + 6 * i, 1, 3, .3, 10); yield
    root = [(SX, -26), (SX, -15), (SX, -8), (SX, -18)]; hold = [(2, -17), (6, -10), (3, -2), (1, -11)]; S['ends'] = list(zip(root, hold)); S['wild'] = 2
    for i in range(5): S['cut'] = EASE['out']((i + 1) / 5) * (1.06 if i == 3 else 1); yield
    c.jolt = 2; hurt = man('hurt').px; S['wild'] = .6
    for i in range(5): me.px = hurt; me.dx = (-1, -2, -1, -2, -2)[i]; yield                                                      # he stems himself against it
    c.gouge(X - 4, Y + 1, 180, 12); c.burst('turf', X, Y, 0, 9, 1.8, 20, 120, lift=1.6, shape='leaf', rest=20, glow=False)
    for i in range(6):
        k = EASE['into']((i + 1) / 6); me.dx = lerp(-2, SX - 10, k); me.px = clip(bend(Cell(hurt), .35 * k).px, me.dx, SX - 1); S['ends'] = [(r, (max(r[0] + 1, h[0] + me.dx), h[1])) for r, h in zip(root, hold)]; S['w'] = 5.4 + 1.4 * math.sin(k * 3); me.shade = round(8 * (1 - k)); S['ring'] = i * .5; yield
    S['cut'] = 0; me.px = {}; me.shade = 0
    for i in range(7): S['w'] = (4, 1.5, .5, .5, .5, .5, .5)[i]; S['hot'] = i in (1, 2); S['low'] = 0 if i < 3 else 18 * (i - 2) / 4; S['top'] = 38 if i < 3 else 38 - 18 * (i - 2) / 4; S['ring'] += .55; yield      # only the ring hangs there
    S['ends'] = [((SX, -14), (6, -12)), ((SX, -8), (-2, 0)), ((SX, -22), (-3, -24)), ((SX, -5), (4, 2))]; S['top'], S['low'] = 38, 0
    for i in range(4): S['w'] = (2, 4.5, 6.5, 7)[i]; S['hot'] = i < 2; S['cut'] = (.35, .8, 1.05, 1)[i]; S['ring'] = S['ring'] + .4 if i < 2 else None; yield
    c.jolt = 2; c.burst('turf', X - 1, Y, 0, 8, 1.7, lift=1.4, shape='leaf', rest=20, glow=False)
    for i in range(6): k = EASE['out']((i + 1) / 6); b = being(kind, i); me.dx = lerp(SX - 8, 0, k); me.px = clip(b.px, me.dx, SX - 2) if k < .97 else b.px; me.shade = round(9 * k); S['cut'] = 1 - k; S['w'] = 7 - 2 * k; yield
    c.thud(X, Y, .7)
    for i in range(3): me.dx = 0; me.px = being(kind, i).px; S['w'] = (2.5, .6, .5)[i]; S['hot'] = True; S['low'] = 0 if i < 2 else 15; S['top'] = 38 if i < 2 else 23; yield
    S['top'] = 0; me.front.clear()
S_all = []
def reach_back(c, me, kind):
    S = S_all[-1]; S.update(w=.5, top=38, low=20, hot=True, cut=0); b = being(kind, 0); me.front.append(lambda sc: S['cut'] > .03 and sc.put(Cell(arms_(kind, S['ends'], sag=2, t=c.t, cut=S['cut'])), X, Y + 1, shadow=False, z=2))
    for i in range(3): S['low'] = (14, 5, 0)[i]; S['w'] = (.5, 3, 6)[i]; me.px = being(kind, i).px; me.shade = 8; yield
    S['hot'] = False
    for i in range(6): k = EASE['into']((i + 1) / 6); me.dx = lerp(0, SX - 14, k); me.px = clip(bend(b, .2 * k).px, me.dx, SX - 1); me.shade = round(8 * (1 - k)); yield
    me.px = {}; me.shade = 0; S['w'] = 4; yield
    S['w'] = 2; S['hot'] = True; yield
    S['w'] = 7; S['ends'] = [((SX, -12), (0, -12)), ((SX, -8), (-3, -6))]; roll = [man('hurt')] * 3 + [man('boulderhead_drop', 2)] * 2 + [man('boulderhead_drop', 3)] * 2; S['hot'] = False
    for i in range(5): k = EASE['out']((i + 1) / 5); me.dx = lerp(SX - 4, 0, k); me.px = clip(man('hurt').px, me.dx, SX - 1); S['cut'] = (.7, 1, .8, .4, 0)[i]; me.shade = round(8 * k); S['w'] = (7, 6, 4, 2, .5)[i]; S['hot'] = i > 2; yield        # set down, not gently
    c.thud(X, Y, .5); S['top'] = 0; me.dx = 0
    for i in range(7): me.px = man('boulderhead_drop', 3 if i < 5 else 2).px if ('boulderhead_drop', 3) in men() else man('hurt').px; yield
    me.front.clear()
# ---- c: Star Glass. black glass, as where a star fell, shoots up out of the turf and shuts over him; it stands; something in it looks out; it goes to pieces
SPIKE = ((-11, 1, -15, 13, 3), (10, 2, 15, 15, 3), (-6, 3, -9, 21, 4), (7, 0, 10, 24, 4), (2, 3, 4, 17, 4), (-9, 0, -10, 25, 4), (4, 1, 6, 30, 5), (-3, 2, -5, 32, 5), (0, 3, 0, 36, 6), (-6, 4, -7, 15, 4), (6, 4, 8, 13, 4))      # foot x y, tip x, how high, half as wide
def spike(x, y, tip, tall, w, k):                   # one crystal: a lit side, a dark side, an edge between them that shines
    px = {}; tall = tall * k; n = max(1, round(tall))
    for i in range(n):
        q = i / tall; cx = x + (tip - x) * q * k; h = w * (1 - max(0, q - .55) / .45) if q > .55 else w * (.8 + .2 * q / .55); a, b = round(cx - h), round(cx + h); e = round(cx - h * .15 + (q - .5) * 2)
        for j in range(a, b + 1): px[j, y - i] = 'b' if j < e and i % 7 not in (3,) else 'y' if j == e and .25 < q < .9 and i % 5 else 'n' if j <= e + max(1, h * .5) else 'p' if (i // 4) % 4 == 1 and i > 6 else 'k'
    return ink(px)
def glass(ks, t=0, thru=None, eye=None):
    px = {}
    for (s_, k) in sorted(zip(SPIKE, ks), key=lambda q: q[0][1]):
        if k > .05: px.update(spike(*s_, k))
    if thru:                                        # what stands in it: a shape a step darker than the glass, a thin violet line round it
        edge = rim(thru); px.update({q: 'p' if q in edge and px[q] != 'k' else dict(b='n', y='b', n='k').get(px[q], px[q]) for q in thru if q in px})
    if eye: px.update({(x + a, y + b): 'k' for x, y in eye for a in range(-2, 4) for b in (-1, 0, 1, 2) if (x + a, y + b) in px}); px.update({q: 'W' if q[1] % 2 else 's' for x, y in eye for q in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))})
    return px
def crack(px, seeds, r, seed=3):                    # pale lines that run out from where it is struck from within
    out = {}
    for j, (x, y) in enumerate(seeds):
        a = seed + j * 2.1
        for i in range(round(r)):
            a += (noise2(i // 3, j, seed) - .5) * 1.5; x += math.cos(a); y += math.sin(a); q = round(x), round(y)
            if q in px: out[q] = 'W'; out.setdefault((q[0] + 1, q[1]), 'i') if (q[0] + 1, q[1]) in px else None
    return out
def glassy(c, me, kind):
    m = man('throw', 0); h = hand_of(m, True); ks = [0.0] * len(SPIKE); star = [0]; me.front.append(lambda sc: star[0] and glint(sc, X + h[0], Y, -h[1], star[0])); cover = {}
    me.front.append(lambda sc: cover and sc.put(Cell(dict(cover)), X, Y + 1, shadow=False, z=2))
    for i in range(4): me.px = m.px; star[0] = (2, 5, 3, 1)[i]; yield
    star[0] = 0; frost = far(m.px, [h]); top = max(frost.values()); order = (0, 1, 2, 3, 9, 10, 4, 5, 6, 7, 8); start = (0, 1, 3, 4, 6, 6, 8, 9, 10, 12, 13)
    for i in range(17):                             # splinter by splinter, uneven, each out in two frames
        for j, s0 in zip(order, start): a = i - s0; ks[j] = 0 if a < 0 else (.62, 1.1, 1.0)[min(2, a)]; a == 0 and c.burst('turf', X + SPIKE[j][0] * 1.3, Y + 3, 0, 2, 1.8, 0 if SPIKE[j][0] > 0 else 180, 60, lift=1.1, shape='leaf', rest=10, life=9, glow=False); a == 1 and setattr(c, 'jolt', max(c.jolt, 1 if j < 6 else 2))
        r = top * i / 9; me.px = {q: ('b' if v in 'Wsoeiyr' else 'n' if v != 'k' else 'k') if frost[q] < r else v for q, v in m.px.items()}; cover.clear(); cover.update(glass(ks)); me.shade = 10; yield
    full = glass([1.0] * len(SPIKE)); new = being(kind, 0); E = [q for q in eyes(kind, new)]; me.px = {}
    for i in range(7): cover.clear(); cover.update(glass([1.0] * len(SPIKE), thru={(x, y): v for (x, y), v in being(kind, i).px.items() if i > 1}, eye=E if i > 2 and i != 5 else None)); yield      # it stands still, then two eyes, a blink
    seeds = [E[0], (-4, -14), (5, -9), (1, -25)]
    for i in range(4): cover.update(crack(full, seeds, (4, 9, 15, 24)[i])); c.jolt = 1 if i < 3 else 3; i == 2 and c.burst('steel', X, Y, 22, 6, 2, lift=1.5, shape='shard', rest=20); yield
    cover.clear(); me.front.clear(); shatter_(c, full)
    for i in range(3): b = being(kind, i); me.px = {q: 'W' if v != 'k' else 'k' for q, v in b.px.items()} if i == 0 else b.px; me.lit = i == 0; yield
    me.lit = False
def shatter_(c, px, n=42, power=3.6, up=2.6, rest=17):
    for q, mx, my in parts(Cell(px), n, seed=4): a = math.atan2(my + 14, mx or .1); c.pieces.append(Piece(q, X + mx, Y + random.uniform(-3, 4), max(0, -my), math.cos(a) * power * random.uniform(.6, 1.3), random.uniform(-.5, .6), up * random.uniform(.4, 1.2) - math.sin(a) * .8, g=.42, spin=random.choice((-1, 0, 1)), rest=rest + random.randrange(14), glow=False))
    c.burst('steel', X, Y, 18, 14, 3, lift=2, shape='shard', rest=26); c.burst('spark', X, Y, 16, 8, 3, lift=1.2, life=12); c.dust(X - 8, Y, 7, -1); c.dust(X + 8, Y, 7, 1); c.jolt = 4; c.lit(X, Y, 26, 4, 'y')
def shell(px, k, low):                              # thin glass close round a body, from the feet up to low: flat faces, a pale seam where two meet
    pts = [(noise2(i, 1, 6) * 44 - 22, -noise2(i, 2, 6) * 40, 'bnbynb'[i % 6]) for i in range(26)]; r = rim(px); out = {}
    def face(x, y): return min(pts, key=lambda p: math.hypot(p[0] - x, p[1] - y))
    for (x, y), v in px.items():
        if -y >= low + 3 * math.sin(x * 1.7): out[x, y] = v; continue
        f = face(x, y); out[x, y] = 'k' if (x, y) in r else ('W' if f[2] == 'y' else 'y') if face(x + 1, y + 1) != f else f[2]
    return out
def glassy_back(c, me, kind):
    b = being(kind, 0); tall = -min(y for _, y in b.px) + 4
    for i in range(8): me.px = shell(b.px, 1, tall * EASE['both']((i + 1) / 8)); i % 3 == 1 and c.burst('turf', X + random.uniform(-6, 6), Y, 0, 3, 1.1, lift=1.2, shape='leaf', rest=12, glow=False); yield
    whole = shell(b.px, 1, 99)
    for i in range(3): me.px = {**whole, **crack(whole, [(0, -12), (3, -20), (-3, -6)], (5, 11, 18)[i], 5)}; c.jolt = 1; yield
    for q, mx, my in parts(Cell(whole), 16, seed=7): c.pieces.append(Piece(q, X + mx, Y + 2, max(0, -my), mx * .07 + random.uniform(-.3, .3), random.uniform(0, .5), random.uniform(-.2, .5), g=.3, spin=random.choice((-1, 0, 1)), rest=15 + random.randrange(5)))
    c.burst('steel', X, Y, 14, 8, 1.4, lift=.9, shape='shard', rest=20); m = man('hurt').px
    for i in range(9): me.px = m if i < 4 else man('lift', 0).px if i < 5 else man('idle').px; yield                                 # it falls off him like thin ice
BACKS = {night: night_back, reach: reach_back, glassy: glassy_back}; LEN = {night: 116, reach: 116, glassy: 116}
SCENES = {n: functools.partial(lambda f, kind: film(kind, f), f) for n, f in dict(night=night, reach=reach, glass=glassy).items()}; LEVELS = {}
