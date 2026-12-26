# limbs_shapes.py: the shapes sheet of the style: looks, shadows, key poses, elements. rows at 1x, below each at 5x
from limbs_man import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/limbs'; INV = {c: q[:3] for q, c in stage.BACK.items()}
def cell(w, h, *what, at=None):                     # px dicts (or (px, x, y)) on the game's grass, root at at
    sc = Stage(176, 100).sc; sc.frame(); im = sc.ground.crop((8, 10, 8 + w, 10 + h)).convert('RGB'); X, Y = at or (w // 2, h - 8)
    for q in what:
        px, x, y = q if isinstance(q, tuple) else (q, 0, 0)
        for (a, b), c in px.items():
            if 0 <= X + a + x < w and 0 <= Y + b + y < h: im.putpixel((X + a + round(x), Y + b + round(y)), INV[c])
    return im
def row(ims): h = max(i.height for i in ims); o = Image.new('RGB', (sum(i.width + 1 for i in ims), h), (10, 10, 14)); x = 0; [(o.paste(i, (sum(j.width + 1 for j in ims[:n]), 0))) for n, i in enumerate(ims)]; return o
def sheet(rows, name, k=5):
    W = max(r.width for r in rows) * k; H = sum(r.height * (k + 1) + 12 for r in rows); o = Image.new('RGB', (W, H), (40, 40, 48)); y = 0
    for r in rows: o.paste(r, (0, y)); y += r.height + 3; o.paste(r.resize((r.width * k, r.height * k), 0), (0, y)); y += r.height * k + 9
    o.save(f'{OUT}/{name}.png'); return o
I = lambda px: ink(px)
def film(fn, w, h, x, y, level, at, foe=None, warm=14):    # a short scene shot for real, one frame of it
    c = Stage(w, h); me = Five(c, x, y, level); f = Foe(c, x + foe[0], y, big=foe[1]) if foe else None; got = []
    def go(): yield from me.stand(warm); yield from fn(c, me, f)
    fr = c.film(go(), n=warm + at + 1); return fr[-1].convert('RGB')
def rest(c, me, f): yield from me.stand(99)
LIT = {1: 2, 2: 4, 3: 5}
def looks():
    A = [film(rest, 60, 46, 30, 38, l, 20 + l) for l in (1, 2, 3)]; D = []; E = []; T = []
    for l in (1, 2, 3):
        c = Stage(60, 46); me = Five(c, 30, 38, l); c.film(me.stand(99), n=36); D.append(cell(60, 46, {p: 'k' for p in me.man().px}, at=(30, 38)))
        c = Stage(60, 46); me = Five(c, 30, 38, l); me.hidden = True; E.append(c.film(me.stand(99), n=61)[-1].convert('RGB'))
    return row(A + D), row(E + [film(lambda c, me, f, d=d: me.play(Key(P[d], 5)), 60, 46, 30, 38, l, 8) for l, d in ((1, 'guard'), (2, 'guard'), (3, 'guard'))])
def burst(c, f, up, ang, size=1.0): star(c, f.x - 3, f.y, up, size * 1.2, ang, 'Wso', spikes=5)
def a_shin(c, me, f):
    me.light('fist', 2); me.light('elbow', 2); yield from me.play(Key(P['wind'], 5)); me.light('shin', 2); K = P['front'].but(view='down', feet=((18, -11), (-2, 0)), lean=-.4); me.fx(lambda k: (lambda F: F.arc((0, -10), 24, 160, 160 - 152 * min(1, (k + 1) / 3), 14, teeth=5, flat=.5, tail=max(0, k - 2) * .16) or F.out(2, max(0, k - 3) / 5))(Fire(k, 2)), 7); yield from me.play(Key(K.but(near=(-13, -10), far=(-8, -13)), 3, 4, 'snap')); K = K.but(near=(-13, -10), far=(-8, -13)); f.hit(2, 0, 2.4, 16, spin=-9); f.flash = 0; burst(c, f, 14, -20, .8); yield from me.play(Key(K, 9))
def a_ball(c, me, f):
    [me.light(l, 2) for l in 'fist elbow shin'.split()]; me.gear.fire.update({'head': 2} if me.level > 2 else {}); yield from me.play(Key(P['hip'], 7)); [me.out(l) for l in 'fist elbow shin'.split()]; c.puffs.clear(); t0 = c.t; X = me.x + 31
    c.each.append(lambda sc, t: sc.put(Cell(I(ball(LIT[me.level], t, me.level, min(1, .55 + (t - t0) * .15))), True), X + (t - t0) * 3.4, me.y, lift=11, shadow=False, z=.8) if t >= t0 + 2 else None); yield from me.play(Key(P['palms'].but(lean=.42, feet=((-11, 0), (8, 0))), 3, 6, 'snap')); c.burst('turf', me.x - 12, me.y, 1, 7, 2, 180, 70, lift=1.4, shape='leaf', rest=20, glow=False); yield from me.play(Key(P['palms'].but(lean=.42, feet=((-11, 0), (8, 0))), 12))
def a_axe(c, me, f):
    [me.light(l, 2) for l in 'fist shin'.split()]; yield from me.play(Key(P['axe'].but(feet=((-3, 0), (9, -25)), near=(-9, -8)), 6)); me.light('heel', 3); D = P['stamp'].but(feet=((-7, 0), (16, -3)), lean=.05, sink=2, near=(-13, -12), far=(3, -12), front=(1, 0, 1, 1), knee=(-1, -1)); me.fx(lambda k: chop(k, me.level, 26, -140, 22), 9, -3, 11, z=.8); yield from me.play(Key(D, 3, 4, 'into')); t0 = c.t; x = me.x + 19
    c.lies.append((Cell(cracks(5)), x, me.y + 1)); me.fx(lambda k: splash(k + 2, me.level, 21), 12, 21, 1, z=-.7); f.hit(1, 0, 0, 20); f.flash = 0; c.thud(x, me.y, 1); c.jolt = 0; yield from me.play(Key(D, 12))
def a_upper(c, me, f):
    n = LIT[me.level]; me.gear.fire.update({'head': 2} if n > 4 else {}); yield from me.play(Key(P['crouch'], 6)); me.light('fist', 1); U = P['upper']; me.fx(lambda k: {}, 1); t0 = c.t
    for z, i in ((-.8, 0), (1.2, 1)):
        def d(sc, t, z=z, i=i):
            k = t - t0; q = coil(n, me.lift + 22, k, min(1, .4 + k * .14), me.level, 0 if k < 9 else (k - 9) / 7, R=15, spin=k * .3, clear=me.lift + 4)[i]; sc.put(Cell(q, True), me.x, me.y, shadow=False, z=z) if q else None
        c.each.append(d)
    def top(sc, t): h = me.at(me.man().handat[0]); sc.put(Cell(I(crest(t, min(1, .4 + (t - t0) * .2), me.level, L=17)), True), h[0], me.y, lift=h[2] + 3, shadow=False, z=.3)
    c.each.append(top); yield from me.play(Key(U, 4, 7, 'snap', lift=14)); f.hit(.7, 0, 4.6, 30, spin=16); f.flash = 0; burst(c, f, 26, -70, .9); yield from me.play(Key(U, 9, 1, lift=24))
def b_elbow(c, me, f):
    me.light('fist', 2); yield from me.play(Key(P['cross'].but(lean=.1), 5)); E = P['elbow'].but(near=(-9, -8), far=(5, -13), lean=.42, elbow=(1, -1), view='down', front=(0, 1, 1, 1)); m = me.man(); a = m.handat[0]; me.gear.fire.pop('fist'); me.fx(lambda k: leap((a[0] - 6, a[1]), (13, -12), min(1, .3 + k * .22), 3, k), 4, z=.9); yield from me.play(Key(E, 3, 7, 'snap')); me.light('elbow', 3); me.gear.grow['elbow'] = .8; me.fx(lambda k: (lambda F: F.arc((5, -8), 13, 80, 80 - 150 * min(1, (k + 2) / 3), 12, teeth=4, tail=max(0, k - 2) * .15) or F.out(2, max(0, k - 4) / 5))(Fire(k, 2)), 8, z=.8); f.hit(2.2, 0, 1.6, 20, spin=8); f.flash = 0; burst(c, f, 13, 0, .7); yield from me.play(Key(E, 9))
def b_runner(c, me, f):
    me.light('heel', 3); yield from me.play(Key(P['low'], 5)); S = P['sweep'].but(feet=((-4, 0), (18, -1)), near=(-12, -1), far=(3, -9), front=(1, 0, 1, 1)); yield from me.play(Key(S, 3, 2, 'snap')); me.gear.fire.pop('heel'); t0 = c.t; x = me.x + 24
    c.each.append(lambda sc, t: sc.put(Cell(I(runner(t, 3, me.level)), True), x + (t - t0) * 3.2, me.y, shadow=False, z=1)); me.fx(lambda k: (lambda F: F.arc((0, -3), 20, 170, 170 - 150 * min(1, (k + 2) / 3), 9, teeth=4, flat=.38) or F.out(2, max(0, k - 1) / 4))(Fire(k, 4)), 5, stay=True); yield from me.play(Key(S, 12))
def b_stamp(c, me, f):
    me.light('fist', 4); yield from me.play(Key(P['wind'], 7)); C = P['cross'].but(lean=.5, near=(21, -11)); yield from me.play(Key(C, 2, 7, 'snap')); me.gear.fire['fist'] = 2; me.gear.grow['fist'] = 1
    def through(sc, t): k = t - t0; F = Fire(k, 3); g = EASE['out'](min(1, (k + 1) / 3)); [F.tongue((0, j * 2.4), j * 23, (27 - abs(j) * 5) * g, 9 - abs(j), 1.1, .25, .06, -j * 14, j, .25) for j in (-2, -1, 0, 1, 2)]; sc.put(Cell(I(F.out(3 if me.level == 3 else 2, max(0, k - 4) / 6)), True), f.x + 5, f.y, lift=13, shadow=False, z=-.5)
    t0 = c.t; c.each.append(through); f.hit(2, 0, 0, 24); f.flash = 0; burst(c, f, 12, 0, .75); yield from me.play(Key(C, 9))
def b_upper(c, me, f):
    me.light('fist', 3); yield from me.play(Key(P['crouch'], 6)); t0 = c.t; x = me.x + 5; U = P['upper']; c.each.append(lambda sc, t: sc.put(Cell(I(sail(t, 4, me.lift + 27, min(1, .5 + (t - t0) * .16), me.level, max(0, t - t0 - 8) / 6)), True), me.x + 1, me.y, shadow=False, z=-.8)); yield from me.play(Key(U, 4, 6, 'snap', lift=14)); f.hit(1, 0, 4.4, 30, spin=16); f.flash = 0; burst(c, f, 27, -60, .9); yield from me.play(Key(U, 9, lift=23))
def poses(level=2):
    B, S = (22, True), (22, False)
    A = [film(a_shin, 78, 74, 26, 64, level, 9, (27, False)), film(a_ball, 92, 74, 24, 64, level, 13), film(a_axe, 86, 74, 26, 64, level, 11, (29, True)), film(a_upper, 74, 74, 28, 68, level, 13, (20, False))]
    C = [film(b_elbow, 78, 74, 24, 64, level, 9, (31, False)), film(b_runner, 100, 74, 26, 64, level, 13), film(b_stamp, 92, 74, 22, 64, level, 10, (35, True)), film(b_upper, 74, 74, 26, 68, level, 13, (22, False))]
    D = [film(fn, w, 78, x, 70, l, 13, foe) for l in (1, 3) for fn, w, x, foe in ((a_ball, 92, 24, None), (a_upper, 76, 28, (20, False)))]
    return row(A), row(C), row(D)
def elements():
    A = [cell(30, 44, I(licks(s, 5, ph=s)), at=(15, 36)) for s in (1, 2, 3, 4, 5)] + [cell(26, 34, I(licks(2, t, ph=1, grow=(t + 1) / 6, tear=max(0, (t - 14) / 7))), at=(13, 26)) for t in (0, 2, 5, 10, 16, 19)]
    B = [cell(52, 32, I(ball(n, 6, l)), at=(40, 16)) for n, l in ((1, 1), (2, 2), (3, 2), (4, 2), (5, 3))] + [cell(52, 32, I(ball(4, 3, 2, .3)), at=(40, 16)), cell(52, 32, I(ball(4, 5, 2, .65)), at=(40, 16)), cell(52, 32, I(ball(4, 20, 2, 1, .55)), at=(40, 16))]
    C = [cell(50, 44, I(strikes(j, 3)), at=(34 if j == 0 else 25, 24)) for j in range(5)] + [cell(50, 44, I(strikes(3, t)), at=(25, 24)) for t in (0, 6)]
    D = [cell(44, 72, *coil(n, 44, 5, k, tear=q), (I(crest(5, k)), 5, -44) if q == 0 else {}, at=(22, 66)) for n, k, q in ((1, 1, 0), (2, 1, 0), (3, .5, 0), (3, 1, 0), (4, 1, 0), (3, 1, .5))]
    E = [cell(56, 46, cracks(t), I(splash(t)), (I(chop(t)), -14, -18) if t < 9 else {}, at=(28, 38)) for t in (0, 2, 4, 9, 26)]
    G = [cell(44, 40, I(leap((-14, -4), (13, -12), k, 3, 4)), at=(22, 34)) for k in (.25, .5, .8)] + [cell(48, 34, I(runner(4, s)), at=(34, 26)) for s in (2, 4)] + [cell(54, 26, I(dart(4, s)), at=(42, 13)) for s in (2, 4)] + [cell(40, 44, I(fan(4, 3)), at=(10, 22))]
    H = [cell(44, 72, I(sail(4 + i, z, h + 10, k, tear=q)), at=(30, 66)) for i, (z, h, k, q) in enumerate(((2, 34, 1, 0), (3, 34, 1, 0), (4, 14, .6, 0), (4, 36, 1, 0), (5, 36, 1, 0), (4, 38, 1, .6)))]
    return [row(q) for q in (A, B, C, D, E, G, H)]
if __name__ == '__main__':
    what = sys.argv[1:] or ['all']
    if 'lo' in what: sheet(looks(), 'lo')
    if 'po' in what: sheet(poses(), 'po')
    if 'el' in what: sheet(elements(), 'el')
    if 'all' in what: sheet([*looks(), *poses(), *elements()], 'shapes')
