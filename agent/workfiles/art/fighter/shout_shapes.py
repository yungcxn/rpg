# shout_shapes.py: the shapes sheet of the style: looks, black shapes, key poses, elements; rows at 1x and below at 5x. prints the box of
# every cell (name x0 y0 x1 y1, on the 5x row). args: names of rows to draw alone
from shout_man import *
from PIL import Image
OUT = f'{ROOT}/agent/scratch/fighter/shout'; INV = {c: q[:3] for q, c in stage.BACK.items()}
def shot(w, h, x, y, level, pose, full=1.0, say='shout', put=(), lie=(), foes=(), t=12, show=True, stones=True, him=True, lift=0):
    """one frame. put: (px, ahead, up, z), lie: (px, ahead), foes: (ahead, big, up, turn)"""
    c = Stage(max(w, 30), max(h, 30)); me = Shouter(c, x, y, level); me.calm = False; me.p = B[pose]; me.full, me.say, me.show, me.stones, me.hidden, me.lift = full, say, show, stones, not him, lift; me.trail = []
    for q, dx in lie: c.lies.append((Cell(q), x + dx, y))
    for dx, big, up, turn in foes: f = Foe(c, x + dx, y, big=big); f.stunned = 30; f.lift, f.turn, f.grip = up, turn, True
    for q, dx, up, z, *raw in put: c.each.append(lambda sc, _, q=q, dx=dx, up=up, z=z, raw=raw: sc.put(Cell(q if raw else ink(q), True), x + dx, y, lift=up, shadow=False, z=z))
    return c.film(n=t)[-1].convert('RGB').crop((0, 0, w, h))
def shot_ground(w, h): c = Stage(max(w, 30), max(h, 30)); return c.film(n=1)[-1].convert('RGB').crop((0, 0, w, h))
def body(level, pose, full=1.0, say='shout', w=64, h=60, x=32, y=48):    # him alone, black
    c = Stage(w, h); me = Shouter(c, x, y, level); me.calm = False; me.p = B[pose]; me.full, me.say = full, say; g = shot_ground(w, h)
    for _ in range(1): me.tick()
    for (a, b), _c in me.cell().px.items():
        if 0 <= x + a < w and 0 <= y + b < h: g.putpixel((x + a, y + b), INV['k'])
    return g
def alone(w, h, put=(), lie=(), x=None, y=None):     # an element on the grass
    x = w // 2 if x is None else x; y = h - 10 if y is None else y; c = Stage(max(w, 30), max(h, 30))
    for q, dx in lie: c.lies.append((Cell(q), x + dx, y))
    for q, dx, up, z, *raw in put: c.each.append(lambda sc, _, q=q, dx=dx, up=up, z=z, raw=raw: sc.put(Cell(q if raw else ink(q), True), x + dx, y, lift=up, shadow=False, z=z))
    return c.film(n=1)[-1].convert('RGB').crop((0, 0, w, h))
def looks(): return [(f'look_{l}', shot(64, 60, 32, 48, l, 'stand', 1, 'set', t=20 + l)) for l in (1, 2, 3)] + [(f'black_{l}', body(l, 'stand', 1, 'set')) for l in (1, 2, 3)]
def left(): return [(f'left_{l}_{n}', shot(64, 60, 32, 48, l, 'stand', f, 'set', t=21)) for l, n, f in ((1, 'full', 1), (1, 'half', .5), (1, 'none', 0), (2, 'full', 1), (2, 'half', .5), (2, 'none', 0), (3, 'full', 1), (3, 'half', .5), (3, 'none', 0))]
def bits(): return [(f'bits_{l}', shot(64, 60, 32, 48, l, 'stand', 1, him=False, t=21)) for l in (1, 2, 3)]
def wave(level, k=1.0, t=3): return [(jaws(level, k, t), 23, 11, 1, *(1,) * (level == 1))] + [(q, 23 + x, u + 1, .5) for q, x, u in carried(level, k, t)]
def a_gather(l): return shot(64, 60, 32, 48, l, 'gather', 1, t=21)
def a_straight(l): return shot(112, 58, 30, 46, l, 'straight', .8, put=[(snap(l, 2), 48, 9, 2, 1)], foes=[(48, False, 1, -8)], stones='back')
def a_heel(l): return shot(112, 58, 30, 46, l, 'heel', .7, put=[(snap(l, 2, 128), 48, 12, 2, 1)], foes=[(48, False, 6, -25)], stones='back')
def a_hammer(l): return shot(114, 58, 30, 46, l, 'hammer', .6, put=[(snap(l, 2, -90), 48, 9, 2, 1)] + clods(l)[:1], lie=[(dent(l, 8), 40)], foes=[(48, False, 0, 0)], stones='back')
def a_wave(l): return shot((112, 128, 140)[l - 1], 66, 28, 54, l, 'wave', .7, put=wave(l), lie=[(swath(l, (50, 62, 74)[l - 1]), 14)], foes=[((67, 80, 94)[l - 1], False, 9, -30)], stones='back')
def a_walk(l): return shot(136, 66, 26, 54, l, 'walk', .35, put=wave(l, .72, 7), lie=[(swath(l, 58), 6)], foes=[(68, False, 5, -20), (90, False, 13, -50)], stones='back')
def b_line(l): return shot(118, 58, 62, 46, l, 'line', .8, put=[streak(l)], lie=[(furrow(50, l), 6)], foes=[(38, False, 3, -8)], stones=False)
def b_elbow(l): return shot(92, 58, 34, 46, l, 'elbow', .6, put=[(sheet({}, bez((-26, -4), (-12, -6), (6, -14)), lambda q: 2 + 6 * q, AIR[l], 8, .8, holes=.2), 0, 0, -.5), (hit(l, 3), 15, 13, -.4)], foes=[(38, False, 6, -16)], stones=False)
def b_roar(l): w = (142, 154, 178)[l - 1]; x = w // 2 - 4; return shot(w, 80, x, 62, l, 'roar', 1, put=[(roar(l, 3), 0, 0, -2, 1), (roar(l, 3, False), 0, 0, 4, 1)], foes=[((60, 66, 78)[l - 1], False, 12, 40), ((-52, -57, -68)[l - 1], False, 9, -35)], stones=False)
def b_flick(l): return shot(104, 58, 26, 46, l, 'flick', .5, 'set', put=[(pebble(l, 0, 14), 42, 14, 2, 1)], foes=[(60, True, 0, 0)], stones='back')
def b_late(l): w = (100, 116, 136)[l - 1]; X = (56, 64, 76)[l - 1]; return shot(w, (84, 98, 112)[l - 1], 24, (70, 84, 98)[l - 1], l, 'flick', .2, 'set', put=[(burst(l, 3), X, 0, -2, 1), (burst(l, 3, False), X, 0, 2, 1)] + [(q, X + x, u, 1) for q, x, u in upheaval(l)], lie=[(pit(l), X)], foes=[(X, False, (38, 50, 66)[l - 1], 120)], stones='back')
def b_raise(l): return shot((64, 76, 96)[l - 1], (72, 96, 112)[l - 1], (32, 38, 48)[l - 1], (62, 86, 102)[l - 1], l, 'raise_', .9, put=[(ruin(l), 0, (41, 48, 56)[l - 1], .2, 1)], lie=[], stones=False)
def b_heave(l): return shot(116, 80, 26, 68, l, 'heave', .4, put=[(ruin(l), 40, (34, 38, 46)[l - 1], 2, 1)], foes=[(74, True, 0, 0)], stones=False)
def streak(l):                                       # he was a line: his own colours drawn out along the furrow, torn
    px = {}; sheet(px, bez((-50, -7), (-30, -9), (-4, -10)), lambda q: 1.5 + 4 * q, AIR[l], 3, .7, holes=.2); sheet(px, bez((-44, -16), (-24, -18), (-6, -17)), lambda q: 1 + 2.6 * q, ('r', 'r', 'w', 'w') if l > 1 else ('y', 'b', 'b', 'n'), 4, .5); sheet(px, bez((-38, -3), (-20, -4), (-6, -4)), lambda q: 1 + 2 * q, ('b', 'n', 'n', 'n'), 6, .6); return px, 0, 0, -.6
def hit(level, n):                                   # where a blow lands: solid uneven wedges, another set for each blow, drawn from its middle
    px = {}; S = (.8, 1, 1.25)[level - 1]
    for a, l, w in (((-64, 9, 5), (-12, 7, 5), (40, 14, 5), (100, 6, 4), (-128, 11, 4), (158, 5, 4)), ((-74, 17, 5), (-20, 7, 5), (24, 10, 4), (-128, 7, 5), (110, 6, 4)), (), ((-30, 18, 5), (18, 7, 4), (76, 11, 4), (-92, 8, 4), (-150, 6, 4), (142, 9, 4)))[n]: wedge(px, (0, 0), a, l * S, w * S, ('W', 's'))
    return px
def clods(level): return [(stone(q, False, x < 0), 40 + x, 4 + u, 1.5) for q, x, u in ((('g2', -10, 1), ('b', 11, 5)), (('t2', -11, 2), ('t1', 12, 2)), (('t1', -13, 3), ('s4', 13, 5), ('c', 17, 13)))[level - 1]]
def poses_a(l=2): return [(f'a_{n}_{l}', f(l)) for n, f in (('gather', a_gather), ('straight', a_straight), ('heel', a_heel), ('hammer', a_hammer), ('wave', a_wave), ('walk', a_walk))]
def poses_b(l=2): return [(f'b_{n}_{l}', f(l)) for n, f in (('line', b_line), ('elbow', b_elbow), ('roar', b_roar), ('flick', b_flick))]
def poses_c(l=2): return [(f'b_{n}_{l}', f(l)) for n, f in (('late', b_late), ('raise', b_raise), ('heave', b_heave))]
def blacks(): return [(f'black_{n}', body(2, n, .7, w=60, h=56, x=26, y=46)) for n in B]
def big(): return [('a_wave_1', a_wave(1)), ('a_wave_3', a_wave(3)), ('b_roar_1', b_roar(1))]
def big2(): return [('b_roar_3', b_roar(3)), ('b_raise_1', b_raise(1)), ('b_raise_3', b_raise(3))]
def big3(): return [('b_late_1', b_late(1)), ('b_late_3', b_late(3))]
def e_wave(): return [(f'wave_{l}_{n}', alone((44, 54, 70)[l - 1], 52, [(jaws(l, k, t, q), 0, 11, 1, *(1,) * (l == 1))] + [(p, x, u + 1, .5) for p, x, u in carried(l, k, t) if q == 0], x=6)) for l, n, k, t, q in ((2, 'birth', .35, 0, 0), (2, 'peak', 1, 3, 0), (2, 'end', .95, 9, .7), (1, 'peak', 1, 3, 0), (3, 'peak', 1, 3, 0), (3, 'end', .95, 9, .7))]
def e_fist(): return [(f'air_{l}_{t}', alone(48, 44, [(snap(l, t), 0, 12, 1, 1)], x=24)) for l in (1, 2, 3) for t in (0, 1, 2, 3, 6)]
def e_bed(): return [(f'bed_{l}_{round(f * 100)}', alone(64, 34, [(rim(l, f, 0), 0, 0, -1, 1)], [(bed(l, f), 0)], y=18)) for l in (1, 2, 3) for f in ((.3, 1) if l != 2 else (.15, .5, 1))]
def e_stone(): return [(f'stone_{n}', alone(22, 26, [(stone(n, n[0] == 's'), 0, 6, 0)])) for n in STONE] + [('pebble_2', alone(34, 26, [(pebble(2), 6, 6, 0, 1)])), ('dent_2', alone(34, 26, [], [(dent(2, 8), 0)]))]
def e_burst(): return [(f'burst_{n}', alone(76, 88, [(burst(l, t), 0, 0, -1, 1), (burst(l, t, False), 0, 0, 2, 1)] + [(q, x, u, 1) for q, x, u in upheaval(l, t)], [(pit(l, t), 0)], y=72)) for n, l, t in (('birth', 2, 1), ('peak', 2, 3), ('end', 2, 9))] + [('pit_2', alone(76, 40, [], [(pit(2), 0)], y=20))]
def e_roar(): return [(f'roar_{n}', alone(136, 60, [(roar(2, t), 0, 0, -1, 1), (roar(2, t, False), 0, 0, 2, 1)], y=40)) for n, t in (('birth', 0), ('peak', 3), ('end', 9))]
def e_ruin(): return [(f'ruin_{n}', alone(w, h, [(ruin(l, g), 0, h // 2 - 14, 0, 1)])) for n, l, g, w, h in (('birth', 2, .45, 34, 40), ('grown', 2, .75, 44, 48), ('1', 1, 1, 40, 44), ('2', 2, 1, 54, 60), ('3', 3, 1, 72, 82))]
ROWS = dict(looks=looks, bits=bits, left=left, blacks=blacks, a=poses_a, b=poses_b, c=poses_c, big=big, big2=big2, big3=big3, e_wave=e_wave, e_fist=e_fist, e_bed=e_bed, e_stone=e_stone, e_burst=e_burst, e_roar=e_roar, e_ruin=e_ruin)
def sheet_(names, name='shapes', k=5, W=1990):
    rows = []
    for n in names:
        q = []; w = 0
        for c in ROWS[n]():
            if w + (c[1].width + 1) * k > W and q: rows.append(q); q = []; w = 0
            q.append(c); w += (c[1].width + 1) * k
        rows.append(q)
    H = sum(max(i.height for _, i in r) * (k + 1) + 12 for r in rows); wide = max(sum((i.width + 1) * k for _, i in r) for r in rows); o = Image.new('RGB', (wide, H), (40, 40, 48)); y = 0
    for r in rows:
        h = max(i.height for _, i in r); x = 0
        for n, i in r: o.paste(i, (x, y)); o.paste(i.resize((i.width * k, i.height * k), 0), (x * k, y + h + 3)); print(n, x * k, y + h + 3, (x + i.width) * k, y + h + 3 + i.height * k); x += i.width + 1
        y += h * (k + 1) + 12
    o.save(f'{OUT}/{name}.png'); return o
if __name__ == '__main__': a = sys.argv[1:]; sheet_(a or list(ROWS), 'try' if a else 'shapes')
