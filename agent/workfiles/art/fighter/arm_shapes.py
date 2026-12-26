# arm_shapes.py: the shapes of the tied arm on one picture, 1x over 5x, to scratch/fighter/arm/shapes.png; "part <name> <k>" one row alone to part.png
import sys
from arm import *
OUT = f'{ROOT}/agent/scratch/fighter/arm'
def shot(w, h, make, at=(0,)):                      # frames at of a small stage
    c = Stage(w, h); g = make(c); return c.film(g, n=max(at) + 1) and [c.sc.frames[i] for i in at]
def row(ims): o = Image.new('RGB', (sum(i.width for i in ims), max(i.height for i in ims)), (106, 150, 70)); x = 0; [(o.paste(i, (sum(j.width for j in ims[:n]), 0))) for n, i in enumerate(ims)]; return o
def black(im):                                      # him alone as ink: what is not the grass
    p = im.load(); land = {stage.RGB[c][:3] if hasattr(stage, 'RGB') else None for c in 'lg'} | {kit_rgb(c) for c in 'lg'}; o = Image.new('RGB', im.size, kit_rgb('l')); [o.putpixel((x, y), kit_rgb('k')) for x in range(im.width) for y in range(im.height) if p[x, y] not in land]; return o
import kit
def kit_rgb(c): return tuple(kit.RGB[c][:3])
def stands(level, view='right', loose=0, pose=None, t=20, w=56, h=46):
    def make(c):
        me = Bound(c, 32, 36, level); me.rest = (pose or me.rest).but(view=view); me.p = me.rest; me.loose = loose; yield from me.stand(t)
    return shot(w, h, make, (t,))[0]
def looks(): return [stands(l, v) for l in (1, 2, 3) for v in ('right', 'down')]
def count(): return [stands(l, loose=n) for l, n in ((2, 0), (2, 1), (2, 2), (2, 3), (2, 4), (1, 3), (3, 5))]
A2 = lambda p, arm, **k: q(p, arm, **k)
def free(me, n): me.loose = n; me.size = lerp(SMALL[me.level], 1, n / TURNS[me.level])
def a1(c, L=2):                                     # light: the free fist, the loose end lashes along
    me = Bound(c, 44, 50, L); f = Foe(c, 77, 50); free(me, 2); W = A2(P['wind'], (-13, -6), far=(2, -9), curl=60); J = A2(P['jab'], (-14, -7), far=(20, -11), lean=.35, curl=70, spread=.8); yield from me.stand(6)
    yield from me.play(Key(W, 6, -2)); me.gust = (-1.4, .32); yield from me.play(Key(J, 3, 5, 'snap', 'f')); f.hit(1.6, 0, 1.2, 16); star(c, f.x - 6, 50, 11, .7); yield from me.play(Key(J, 6, 1))
def a2(c, L=2):                                     # heavy: it strikes through the cloth, as far as it is loose
    me = Bound(c, 33, 50, L); f = Foe(c, 77, 50, big=True); free(me, TURNS[L] - (L > 1)); yield from me.stand(6)
    yield from me.play(Key(A2(P['wind'], (-19, -17), lean=-.35, sink=3, far=(9, -12), curl=70, spread=.8), 7, -2)); me.rip = 1; me.gust = (-1.6, .5); S_ = A2(P['cross'], (30, -8), lean=.3, sink=3, bow=-1, far=(-10, -7), feet=((-13, 0), (8, 0)), head=(3, -4), spread=1.1, curl=30); yield from me.play(Key(S_, 3, 8, 'snap')); me.rip = 0
    rend(c, 69, 50, 12, 0, L); f.hit(2, 0, 0, 20, size=2); yield from me.play(Key(S_, 8, 1))
def a3(c, L=2):                                     # held: all off: it drags him through everybody
    me = Bound(c, 6, 50, L); f = Foe(c, 58, 50); free(me, TURNS[L]); D = Q(roll=62, arm=(4, -40), far=(5, -20), feet=((-7, 4), (3, 6)), spread=1.2, curl=30, bow=-1, view='right'); me.p = D; me.lift = 5; me.rip = 1
    yield from me.play(Key(D, 9, 26, 'line', lift=5)); f.hit(2, 0, 3, 20, spin=12); rend(c, 60, 50, 12, -10, L); yield from me.play(Key(D, 6, 6, lift=5))
def b1(c, L=2):                                     # light: he holds it down with his other hand and kicks
    me = Bound(c, 34, 50, L); f = Foe(c, 63, 50); free(me, 0); H = A2(P['guard'], (8, -2), hold=True); K = A2(P['round'], (3, -4), view='right', hold=True, feet=((18, -19), (-2, 0)), lean=-.45); yield from me.play(Key(H, 8), Key(H.but(sink=3, lean=.2), 5), Key(K, 3, 4, 'snap', 'N')); f.hit(1.7, 0, 2, 16); star(c, f.x - 5, 50, 17, .8); yield from me.play(Key(K, 6))
def a4(c, L=2):                                     # heavy, no man's blow: the arm stops, its hide flies on, as far as it was loose
    me = Bound(c, 16, 50, L); f = Foe(c, 80, 50); free(me, TURNS[L]); W = A2(P['wind'], (-15, -19), lean=-.35, sink=3, far=(9, -12), curl=70, spread=.8); yield from me.play(Key(W, 7)); me.rip = 1; me.gust = (-1.6, .5)
    S_ = A2(P['cross'], (30, -9), lean=.3, sink=3, bow=-1, far=(-10, -7), feet=((-13, 0), (8, 0)), head=(3, -4), spread=1, curl=22); yield from me.play(Key(S_, 3, 4, 'snap')); me.rip = 0; t0 = c.t; x0 = me.x + 34
    def fly(sc, t):
        k = (t - t0) / 12
        if k < 1: sc.put(Cell(shedding(L, k, TURNS[L]), True), x0 + 34 * EASE['out'](k), 53, lift=13, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1) if abs(a) + abs(b) * 3 < 10}), x0 + 34 * EASE['out'](k), 51)
    c.each.append(fly); yield from me.play(Key(S_.but(curl=5), 4)); f.hit(1.6, 0, 2, 20, spin=10); yield from me.play(Key(S_, 8))
def b2(c, L=2):                                     # heavy, no man's blow: let go it dives under the turf, runs where he looks and comes up under one
    me = Bound(c, 20, 50, L); f = Foe(c, 76, 50); free(me, 0); H = A2(P['low'], (5, -6), hold=True, lean=-.1); yield from me.play(Key(H, 6)); free(me, TURNS[L]); me.rip = 1
    D = A2(P['crouch'], (15, 1), lean=.55, sink=5, far=(-9, -12), feet=((-11, 0), (5, 0)), hands='palm', dig=True, bow=-1, view='right'); yield from me.play(Key(D, 3, 3, 'snap')); me.rip = 0; t0 = c.t; x0 = me.x + 16; c.thud(x0 + 3, 52, .3)
    def under_(sc, t):
        k = t - t0; n = min(34, k * 6); sc.flat(Cell(hole(7, 2)), x0, 51)
        if k < 7: sc.put(Cell(ink(furrow(n, L, 3))), x0 + 6, 51, shadow=False, z=-1)
        else: sc.flat(Cell({q_: v for q_, v in furrow(34, 1, 3, True).items()}), x0 + 6, 51); sc.flat(Cell(hole(10, 5)), f.x0, 51); up = (12, 24, 27, 27)[min(3, k - 7)] * {1: .8, 2: 1, 3: 1.2}[L]; sc.put(Cell(Risen(L, up, 3, 1.2 if k < 10 else .9, 10 if k < 10 else 60).px, True), f.x0, 52, shadow=False, z=1)
    f.x0 = f.x; c.each.append(under_); yield from me.play(Key(D, 7)); f.hit(.4, 0, 4.2, 30, spin=9); f.lift = 16; c.thud(f.x0, 51, 1.1); yield from me.play(Key(D.but(sink=4), 8))
def b3(c, L=2):                                     # held: it has got one by the head and beats the ground with it, he hangs on
    me = Bound(c, 34, 50, L); f = Foe(c, 52, 50); free(me, TURNS[L]); f.grip = True; f.z = -1; G = A2(P['leap'], (12, -22), far=(4, -18), sink=-6, lean=.2, feet=((-13, -10), (-8, -4)), spread=.9, curl=55)
    def hold(sc, t): m = me.man(); f.x = me.x + m.B[2][0] + 5; f.lift = max(0, me.lift - m.B[2][1] - 10); f.stunned = 9
    c.each.append(hold); yield from me.play(Key(G, 8)); me.rip = 1; D = A2(P['leap'], (21, -7), far=(8, -13), sink=-5, lean=.6, feet=((-15, -14), (-11, -7)), spread=.8, curl=70); yield from me.play(Key(D, 3, 3, 'snap')); me.rip = 0; rend(c, f.x, 51, 2, -90, L); c.thud(f.x, 50, 1.1); yield from me.play(Key(D, 6))
def b4(c, L=2):                                     # light held: it takes hold of the ground, he is slung over it feet first
    me = Bound(c, 22, 50, L); f = Foe(c, 68, 50); free(me, TURNS[L]); H = A2(P['low'], (13, 0), hold=False, spread=1.3, curl=60); yield from me.play(Key(H, 7)); x0 = me.x + 14
    for i in range(9): e = (i + 1) / 9; g_ = math.radians(170 - 120 * e); me.x = x0 + math.cos(g_) * 14; me.lift = max(0, math.sin(g_) * 13); me.calm = False; me.smear = 'NF'; me.p = Q(roll=-20 - 80 * e, arm=(x0 - me.x, me.lift - 3), plant=True, bow=-1, far=(-6, -12), feet=((-2, 9), (3, 9)) if i > 4 else ((2, 4), (6, 2)), spread=1.3, curl=60); yield
    f.hit(2.4, 0, 2.4, 20); star(c, f.x - 5, 50, 14, 1); yield from me.hold_(6) if hasattr(me, 'hold_') else c.hold(6)
KEYS = dict(a1=(a1, (13, 15, 17)), a2=(a2, (12, 15, 17)), a3=(a3, (5, 9, 11)), a4=(a4, (9, 13, 16)), b1=(b1, (12, 15, 17)), b2=(b2, (8, 14, 18)), b3=(b3, (7, 10, 12)), b4=(b4, (9, 13, 16)))
def key(n, L=2, one=None): fn, at = KEYS[n]; return shot(100, 60, lambda c: fn(c, L), at if one is None else (at[one],))
def e_rend(L):                                      # the burst alone, frame by frame
    def make(c): yield; rend(c, 18, 24, 5, 0, L); yield from c.hold(12)
    return shot(44, 44, make, (1, 2, 4, 5, 6))
def e_rake(L):                                      # its smear alone: an arc over the grass
    def make(c):
        W = [((12 + 42 * math.sin(a), 6 + 16 * math.cos(a) * 1.2), 0, 1) for a in (0, .35, .75, 1.15, 1.5)]
        def d(sc, t): px = rake(W[max(0, t - 2):t + 2], L, t) if t < 6 else {}; sc.put(Cell(ink(px), True), 0, 36, shadow=False) if px else None
        c.each.append(d); yield from c.hold(8)
    return shot(66, 44, make, (1, 3, 5))
def e_cloth():                                      # the loose end alone: a turn slips off, it streams, it falls and lies
    def make(c):
        def d(sc, t):
            if t < 10: C = [(50, -14), (45, -17), (40, -14), (37, -9)]
            elif t < 20: C = [(52 - i * 4.4, -15 - .3 * i + (i / 9) ** 1.5 * 5 * math.sin(i * .8 + 1)) for i in range(11)]
            elif t < 30: C = [(50, -13), (45, -15), (39, -14), (33, -10), (30, -5), (25, -2), (18, -2), (12, -4)]
            else: sc.flat(Cell(shred()), 32, 34); return
            sc.put(Cell(ink(ribbon(C, 5, {0: 0, 1: 1.2, 2: 2}[t // 10])), True), 0, 34, shadow=False)
        c.each.append(d); yield from c.hold(40)
    return shot(60, 44, make, (5, 15, 25, 35))
def e_shed(L): return shot(66, 44, lambda c: (c.each.append(lambda sc, t: sc.put(Cell(shedding(L, t / 12, TURNS[L]), True), 26 + t * 1.2, 24, shadow=False) if t < 12 else None), c.hold(12))[1], (1, 6, 10))
def e_furrow(L):                                    # it runs under the turf, it comes up, what stays
    def make(c):
        def d(sc, t):
            sc.flat(Cell(hole(7, 2)), 10, 48)
            if t < 9: sc.put(Cell(ink(furrow(min(34, t * 6), L, 3))), 16, 48, shadow=False)
            else: sc.flat(Cell({q_: v for q_, v in furrow(34, 1, 3, True).items()}), 16, 48); sc.flat(Cell(hole(10, 5)), 56, 48)
            if 9 <= t < 20: sc.put(Cell(Risen(L, 27 * {1: .8, 2: 1, 3: 1.2}[L], 3).px, True), 56, 49, shadow=False)
        c.each.append(d); yield from c.hold(30)
    return shot(76, 58, make, (5, 12, 25))
def e_breath(L):
    def make(c):
        me = Bound(c, 34, 34, L); free(me, TURNS[L])
        for i in range(26): breath(c, me, L); yield
    return shot(56, 44, make, (24,))
ROWS = {f'rend{L}': (lambda L=L: row(e_rend(L))) for L in (1, 2, 3)} | dict(rake=lambda: row([i for L in (1, 2, 3) for i in e_rake(L)[1:]]), cloth=lambda: row(e_cloth()), shed=lambda: row([i for L in (1, 2, 3) for i in e_shed(L)[:2 + (L == 2)]]), furrow=lambda: row(e_furrow(2) + e_furrow(3)[:2] + e_furrow(1)[1:2]), breath=lambda: row([i for L in (1, 2, 3) for i in e_breath(L)])) | {f'key_{n}': (lambda n=n: row(key(n))) for n in KEYS} | {f'lv_{n}_{L}': (lambda n=n, L=L: row(key(n, L))) for n in KEYS for L in (1, 3)} | dict(looks=lambda: row(looks()), black=lambda: row([black(i) for i in looks()]), count=lambda: row(count()))
def pair(*q_): return [i for n, L, k in q_ for i in key(n, L)[k:k + 1]]
ROWS |= dict(a_1=lambda: row(pair(('a1', 2, 0), ('a1', 2, 2), ('a2', 2, 0), ('a2', 2, 1))), a_2=lambda: row(pair(('a4', 2, 0), ('a4', 2, 1), ('a3', 2, 0), ('a3', 2, 2))), b_1=lambda: row(pair(('b1', 2, 0), ('b1', 2, 2), ('b2', 2, 1), ('b2', 2, 2))), b_2=lambda: row(pair(('b4', 2, 1), ('b4', 2, 2), ('b3', 2, 0), ('b3', 2, 2))),
    lv_a=lambda: row(pair(('a4', 1, 1), ('a4', 3, 1), ('a3', 1, 0), ('a3', 3, 0))), lv_b=lambda: row(pair(('b2', 1, 2), ('b2', 3, 2), ('b3', 1, 1), ('b3', 3, 0))), rends=lambda: row(e_rend(1)[:4] + e_rend(2)[:5]), rends3=lambda: row(e_rend(3)[:5] + [e_rake(L)[1] for L in (1, 2, 3)]))
HOLD = lambda: [stands(l, pose=Q(sink=2, lean=.12, arm={1: (3, -10), 2: (-13, -4), 3: (-17, -3)}[l], far=(6, -9), feet=((-7, 0), (6, 0)), hold=True, spread=.7, curl=62)) for l in (1, 2, 3)]
ROWS |= dict(hold=lambda: row(HOLD()), counts=lambda: row([stands(l, loose=n, w=70) for l, n in ((2, 1), (2, 3), (2, 4), (3, 5))]), new=lambda: row(looks()))
FINAL = ('looks', 'black', 'count', 'a_1', 'a_2', 'lv_a', 'b_1', 'b_2', 'lv_b', 'cloth', 'rends', 'rends3', 'shed', 'furrow')
def sheet(names):
    R = [ROWS[n]() for n in names]; W = max(r.width for r in R); H = sum(r.height for r in R); o = Image.new('RGB', (W, H), kit_rgb('l')); y = 0
    for r in R: o.paste(r, (0, y)); y += r.height
    return o
if __name__ == '__main__':
    if sys.argv[1:2] == ['part']: o = sheet(sys.argv[2].split(',')); k = int(sys.argv[3]); o.resize((o.width * k, o.height * k), 0).save(f'{OUT}/part.png'); print(o.size)
    else: o = sheet(FINAL); b = o.resize((o.width * 5, o.height * 5), 0); f = Image.new('RGB', (b.width, b.height + o.height + 4), kit_rgb('k')); f.paste(o, (0, 0)); f.paste(b, (0, o.height + 4)); f.save(f'{OUT}/shapes.png'); print(f.size)
