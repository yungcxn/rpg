# kindle_shapes.py: the shapes sheet of the style: bodies, looks, loads, shots, key poses, elements; rows at 1x, below each at 5x; prints the box of every cell
from kindle_art import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/kindle'; INV = {c: q[:3] for q, c in stage.BACK.items()}
def cell(w, h, *what, at=None):
    sc = Stage(176, 100).sc; sc.frame(); im = sc.ground.crop((8, 10, 8 + w, 10 + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    for q in what:
        px, x, y = q if isinstance(q, tuple) else (q, 0, 0)
        for (a, b), c in px.items():
            if 0 <= X + a + x < w and 0 <= Y + b + y < h: im.putpixel((X + a + round(x), Y + b + round(y)), INV[c])
    return im
I = lambda px: ink(px)
def row(ims): h = max(i.height for i in ims); o = Image.new('RGB', (sum(i.width + 1 for i in ims), h), (10, 10, 14)); x = 0; [(o.paste(i, (sum(j.width + 1 for j in ims[:n]), 0))) for n, i in enumerate(ims)]; return o
def sheet(rows, name, k=5):
    W = max(r.width for r in rows) * k; H = sum(r.height * (k + 1) + 12 for r in rows); o = Image.new('RGB', (W, H), (40, 40, 48)); y = 0
    for r in rows: o.paste(r, (0, y)); y += r.height + 3; o.paste(r.resize((r.width * k, r.height * k), 0), (0, y)); y += r.height * k + 9
    o.save(f'{OUT}/{name}.png'); return o
def film(fn, w, h, x, y, level, at, foe=None, warm=6):    # a short scene shot for real, one frame of it
    c = Stage(w, h); me = Kindler(c, x, y, level); f = Foe(c, x + foe[0], y, big=foe[1]) if foe else None
    def go(): yield from me.stand(warm); yield from fn(c, me, f)
    return c.film(go(), n=warm + at + 1)[-1].convert('RGB')
def carry(stage):
    def go(c, me, f): me.take(stage); yield from me.stand(99)
    return go
def shadow(stage, level, w=66, h=56, x=26, y=48):
    c = Stage(w, h); me = Kindler(c, x, y, level); me.take(stage); c.film(me.stand(99), n=8); return cell(w, h, {p: 'k' for p in me.man().px}, at=(x, y))
def put(c, fn, x, y, up=0, z=1, inked=True):         # an element on the stage by its age
    t0 = c.t; c.each.append(lambda sc, t: (lambda q: sc.put(Cell(ink(q) if inked else q, True), x() if callable(x) else x, y, lift=up, shadow=False, z=z) if q else None)(fn(t - t0)))
def struck(f, *a, **k): f.hit(*a, **k); f.flash = 0
def tap(c, me, f): yield from me.play(Key(held(0), 3)); me.drop(); put(c, lambda k: fly(0, k), lambda t0=c.t: me.x + 27 + (c.t - t0) * 3, me.y, 11); yield from me.play(Key(Q['tap'], 3, 2, 'snap')); yield from me.play(Key(Q['tap'], 20))
def loose(stage):
    def go(c, me, f):
        me.take(stage); yield from me.play(Key(me.rest.but(lean=-.12), 5)); me.drop(); P_ = Q['strike'] if stage < 4 else Q['shove']; t0 = c.t; put(c, lambda k: fly(stage, k + 2 * (stage == 2)), lambda: me.x + (32, 32, 34, 36, 36)[stage] + (c.t - t0) * 2, me.y, 13); yield from me.play(Key(P_, 3, 4, 'snap')); c.burst('turf', me.x - 12, me.y, 1, 7, 2, 180, 70, lift=1.4, shape='leaf', rest=20, glow=False); yield from me.play(Key(P_, 20))
    return go
def great(c, me, f):                                 # the fifth: it goes one way, he the other, his heels plough
    me.take(5); yield from me.play(Key(me.rest, 5)); me.drop(); x0 = me.x; t0 = c.t; put(c, lambda k: fly(5, k), lambda: x0 + 34 + (c.t - t0) * 2.4, me.y, 15); c.lies.append((Cell(singed(-12, 26, 3)), x0 + 34, me.y + 1))
    yield from me.play(Key(Q['great'], 4, -14, 'snap')); c.lies.append((Cell({(x, y + (x // 5) % 2): 'w' if y == 0 else 'g' for x in range(0, 17) for y in (0, 1)}), me.x + 6, me.y)); c.burst('dirt', me.x - 8, me.y, 1, 9, 2.4, 180, 60, lift=1.6, shape='chip', rest=20, glow=False); yield from me.play(Key(Q['great'], 20))
def lands(stage):
    def go(c, me, f): yield; struck(f, 1.6, 0, .8, 20); put(c, lambda k: blow(stage, k), f.x - 9 - stage, f.y, 11, z=5 if stage < 5 else -1); yield from me.stand(30)
    return go
HB = {1: 5, 2: 6, 3: 7}                              # the ball of the heavies by level, whole, no mouths
def ball(level): return lambda t: sun(t, HB[level] - .1)
def a_low(c, me, f): me.take(0); me.gear.load = ball(me.level); me.gear.ball = (19, -7); yield from me.play(Key(Q['low'], 6)); yield from me.play(Key(Q['low'], 20))
def a_up(c, me, f):                                  # the foe is on the ball, the ball on the palm, he a straight line under both
    me.gear.load = ball(me.level); me.gear.ball = (19, -7); yield from me.play(Key(Q['low'], 5)); me.gear.ball = (10, -36); put(c, lambda k: wake(k, me.level), lambda: me.x + 2, me.y, 0, z=-1, inked=False); yield from me.play(Key(Q['up'], 4, 7, 'snap', lift=13)); struck(f, .8, 0, 3.4, 30, spin=9); f.lift = 37; f.x += 4; put(c, lambda k: wedges((13, 15, 17)[me.level - 1], 5, k + 1, -75, 8, 170, w=.42), me.x + 12, f.y, 50, z=-.5); yield from me.play(Key(Q['up'], 20))
def a_top(c, me, f): me.lift = 16; me.gear.load = ball(me.level); me.gear.ball = (7, -46); yield from me.play(Key(Q['top'], 5, lift=16)); yield from me.play(Key(Q['top'], 20))
def a_rain(c, me, f):
    me.drop(); me.lift = 8; n = (4, 7, 10)[me.level - 1]; put(c, lambda k: shower(4 + k * .25, n, (30, 38, 46)[me.level - 1]), me.x, me.y, (46, 50, 54)[me.level - 1], z=4); yield from me.play(Key(Q['rain'], 5, lift=0))
    struck(f, 1, 0, 0, 20); put(c, lambda k: one(k + 3), f.x - 4, f.y, 9, z=5); [put(c, lambda k, j=j: one(k + j * 4), me.x + x, me.y + y, 6) for j, (x, y) in enumerate(((-27, 3), (-40, -3), (22, 7))[:me.level])]; yield from me.play(Key(Q['rain'], 20))
def b_heel(c, me, f): me.gear.load = ball(me.level); me.gear.ball = (-23, -19); yield from me.play(Key(Q['heel'], 5)); yield from me.play(Key(Q['heel'], 20))
def spin(c, me, at, k, tail=0, a1=0, z=(-1, 1.2), R=None):
    for i in (0, 1): t0 = c.t; c.each.append(lambda sc, t, i=i: sc.put(Cell(band(t - t0, k, R=R or (25, 28, 32)[me.level - 1], a1=a1, sweep=(56, 70, 84)[me.level - 1], w=(10, 13, 16)[me.level - 1], tall=1, flat=.2, tail=tail, at=at)[i], True), me.x, me.y, lift=me.lift, shadow=False, z=z[i]))
def b_away(c, me, f): me.gear.load = None; put(c, lambda k: ball(me.level)(k), lambda: me.x - 25, me.y, 22, z=1.5); yield from me.play(Key(Q['away'], 4, 3, lift=6)); yield from me.play(Key(Q['away'], 20))
def b_through(c, me, f):
    me.drop(); yield from me.play(Key(Q['away'], 3, 2, lift=6)); spin(c, me, (-2, -13), 1, a1=-4); yield from me.play(Key(Q['through'], 3, 5, 'snap', lift=7)); put(c, ball(me.level), lambda: me.x + 23, me.y, 20, z=1.4); struck(f, 2.6, 0, 1.6, 20, spin=8); f.lift = 9; put(c, lambda k: wedges((9, 11, 14)[me.level - 1], 5, k + 1, 0, 14, 230, w=.45), me.x + 27, f.y, 20, z=1.2); yield from me.play(Key(Q['through'], 20))
def b_stood(c, me, f): me.drop(); yield from me.play(Key(Q['away'], 3)); spin(c, me, (2, -7), 1, .5, 8, (-1, -1), 27); yield from me.play(Key(Q['stood'], 4, 4, 'snap')); yield from me.play(Key(Q['stood'], 20))
def c_lift(c, me, f): me.gear.load = ball(me.level); me.gear.ball = (4, -37); yield from me.play(Key(Q['lift'], 5)); yield from me.play(Key(Q['lift'], 20))
FLAT = (14, 40)                                      # the palms look at the ground
def c_drive(c, me, f): me.drop(); me.gear.ball = FLAT; yield from me.play(Key(Q['lift'], 3)); yield from me.play(Key(Q['drive'], 3, 3, 'into')); x = me.x + 15; c.lies.append((Cell(cracks(0)), x + 2, me.y + 1)); put(c, lambda k: {p: v for p, v in {**wedges(15, 6, k + 1, -80, 5, 190, w=.45), **{(a, b): v for (a, b), v in ball(me.level)(k).items() if b < 3}}.items() if p[1] < 3}, x, me.y, 1, z=.8); yield from me.play(Key(Q['drive'], 20))
def c_under(c, me, f): me.drop(); me.gear.ball = FLAT; yield from me.play(Key(Q['drive'], 4)); x = me.x + 15; c.lies.append((Cell(cracks(9)), x + 2, me.y + 1)); put(c, lambda k: under(k, 8, 46), x, me.y, 0, inked=False); yield from me.play(Key(Q['drive'], 20))
def c_stand(c, me, f):                               # one, three, five: the tallest where the foe stands, no two alike
    me.drop(); me.gear.ball = FLAT; yield from me.play(Key(Q['drive'], 4)); x = me.x + 15; c.lies.append((Cell(cracks(16)), x + 2, me.y + 1)); row_ = {1: ((34, 26, 0),), 2: ((17, 16, 1), (41, 34, 2), (65, 22, 3)), 3: ((14, 14, 1), (32, 26, 2), (55, 42, 0), (78, 30, 3), (97, 18, 5))}[me.level]
    [put(c, lambda k, h=h, s=s: stands(h, k, seed=s), x + a, me.y + (0, 3, -2, 2, -1)[i], 0, z=-.5 if a == max(row_, key=lambda r: r[1])[0] else 1) for i, (a, h, s) in enumerate(row_)]
    if f: f.x = x + max(row_, key=lambda r: r[1])[0] + 2; struck(f, .3, 0, 3, 20, spin=9); f.lift = {1: 25, 2: 32, 3: 40}[me.level]
    yield from me.play(Key(Q['drive'], 20))
def light(level=2): return [film(tap, 72, 50, 22, 42, level, 8), film(loose(1), 80, 50, 24, 42, level, 9), film(loose(2), 84, 50, 24, 42, level, 9), film(loose(3), 88, 54, 24, 46, level, 9)], [film(loose(4), 92, 58, 26, 50, 3, 9), film(great, 100, 58, 40, 50, 3, 10)]
def heavies(level=2):
    return ([film(a_low, 60, 90, 34, 82, level, 7), film(a_up, 92, 90, 34, 82, level, 10, (36, False)), film(a_top, 60, 90, 28, 88, level, 6), film(a_rain, 116, 90, 58, 82, level, 8, (34, False))],
        [film(b_heel, 64, 60, 36, 52, level, 7), film(b_away, 72, 60, 38, 52, level, 5), film(b_through, 110, 60, 34, 52, level, 7, (54, False)), film(b_stood, 76, 60, 36, 52, level, 8)],
        [film(c_lift, 56, 72, 26, 64, level, 7), film(c_drive, 66, 62, 22, 54, level, 7), film(c_under, 100, 62, 20, 54, level, 6), film(c_stand, 116, 76, 18, 68, level, 6, (40, False))])
def turned(stage, view, level): c = Stage(60, 58); me = Kindler(c, 24, 48, level); me.view = view; me.take(stage); return c.film(me.stand(99), n=9)[-1].convert('RGB')
def motes(level): c = Stage(56, 46); me = Kindler(c, 22, 38, level); me.hidden = True; return c.film(me.stand(99), n=61)[-1].convert('RGB')
def black(im, *a, **k):                              # what is his, what is fire, what is foe, all black: the grass is known by its two greens
    p = im.load(); out = cell(im.width, im.height); q = out.load(); G = {INV['l'], INV['g']}; [q.__setitem__((x, y), INV['k']) for x in range(im.width) for y in range(im.height) if p[x, y] not in G]; return out
def table():                                         # the whole sheet: (name, picture) a row
    n = lambda pre, ims: [(f'{pre}{i}', im) for i, im in enumerate(ims, 1)]; C6 = lambda fn, w, h, at: [cell(w, h, I(fn(k)), at=at) for k in range(6)]
    shine = lambda l: film(lambda c, me, f: (c.lies.append((Cell(bent(3)), me.x + 6, me.y + 1)) if l == 3 else None, (yield from me.stand(99)))[1], 56, 46, 22, 38, l, 14 + l, warm=20)
    look = [shine(l) for l in (1, 2, 3)]; loads = [film(carry(k), 66, 56, 24, 48, l, 5) for k, l in ((1, 1), (2, 2), (3, 2), (4, 3), (5, 3))]; a, b = light(); A, B, C = heavies(2)
    R = [n('body_', C6(lambda k: BODIES[k](0), 40, 42, (19, 25))) + [(f'body_black_{k}', cell(40, 42, {p: 'k' for p in I(BODIES[k](4))}, at=(19, 25))) for k in range(6)],
        n('look_', look) + n('look_black_', [shadow(0, l, 56, 46, 22, 38) for l in (1, 2, 3)]) + n('motes_', [motes(l) for l in (1, 2, 3)]), n('load_', loads) + n('load_black_', [shadow(k, l, 66, 56, 24, 48) for k, l in ((1, 1), (3, 2), (5, 3))]),
        [(f'load_{v}_{k}', turned(k, v, l)) for v in ('down', 'up') for k, l in ((1, 1), (3, 2), (4, 3), (5, 3))], n('shot_', C6(lambda k: fly(k, 2 if k != 2 else 5), 52, 44, (34, 25))), n('light_', a + b), n('light_black_', map(black, a + b))]
    for name, fr in (('a', A), ('b', B), ('c', C)): R += [n(f'{name}_', fr), n(f'{name}_black_', map(black, fr))]
    big = lambda l: [film(a_rain, 126, 100, 62, 90, l, 8, (34, False)), film(b_through, 116, 70, 38, 60, l, 7, (56, False)), film(c_stand, 150, 86, 18, 76, l, 6, (40, False))]
    R += [n('big1_', big(1)), n('big3_', big(3)), n('land_', [cell(56, 56, I(blow(k, 1)), at=(26, 30)) for k in range(6)]), n('land_end_', [cell(56, 56, I(blow(k, 3)), at=(26, 30)) for k in range(6)])]
    R += [n('birth_', [cell(26, 40, I(pilot(0, l)), at=(13, 24)) for l in (1, 2, 3)] + [cell(34, 40, I(ball(l)(2)), at=(17, 24)) for l in (1, 2, 3)]) + n('rain_', [cell(84, 70, I(shower(t)), at=(42, 42)) for t in (1, 3, 5)]),
        n('band_', [cell(66, 44, *band(3, k, tail=ta), at=(33, 36)) for k, ta in ((.4, 0), (1, 0), (1, .45))]) + n('wake_', [cell(40, 60, wake(2, 3), at=(32, 48))]) + n('crack_', [cell(54, 34, cracks(t), at=(22, 17)) for t in (0, 14)]) + [('singed', cell(64, 20, singed(-29, 29), at=(32, 12)))],
        n('stand_', [cell(36, 56, I(stands(h, t, k, sd, tear=te)), at=(18, 48)) for h, t, k, sd, te in ((22, 0, .45, 0, 0), (18, 2, 1, 0, 0), (28, 4, 1, 1, 0), (42, 6, 1, 2, 0), (28, 9, 1, 1, .5))]) + [('under', cell(64, 46, under(0), at=(8, 38)))]]
    out = []                                         # no row wider than 399 px, so the 5x stays under 2000
    for r in R:
        w = 400
        for name, im in r:
            if w + im.width > 399: out.append([]); w = 0
            out[-1].append((name, im)); w += im.width + 1
    return out
def boxes(rows, k=5):                                # where every cell lies in shapes.png, at 5x
    y = 0; out = []
    for r in rows:
        h = max(im.height for _, im in r); y += h + 3; x = 0
        for name, im in r: out.append(f'{name} {x * k} {y} {(x + im.width) * k} {y + im.height * k}'); x += im.width + 1
        y += h * k + 9
    return out
if __name__ == '__main__':
    R = table(); sheet([row([im for _, im in r]) for r in R], 'shapes'); print('\n'.join(boxes(R)))
