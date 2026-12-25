# spadefx_moves.py: what lies on the shovel, flies off it and comes out of the ground (shovelload.py, loadhill.py), by the shovel's level, for game.py.
# heap1 2 3: what is on the blade after one, two, three lights, laid at spade_moves.py's num heap, picture n of 23, no clock
# clod0 .. bone rib shin skull board: the load in the air (which comes when: shovelload.py what, toss, drive), sod: lawn the burst throws, skulls1 2 3 (level 3): out of the hill as it breaks up; a quarter
#   turn a picture, 3 frames each in the air
# spout1 2 3: the ground goes up where the blade comes out, by the heap's height; gash: what it cut there, flat, 60 frames, drawn right down up
# the hill, round the place where the load went in, one after the other: mouth: 9 pictures, share of the load that is in; heave: the lawn rises and cracks, 15 frames; burst 8 frames, stand; level 2: fall
#   the coffin opens (planks, 14 frames of 2, then they lie; over the hill, uplanks behind it) and the hill settles; sink; bones: left for 22 frames, the last 10 they blink. bare (level 3) stands without
#   its skulls. torn: the bare ground under it from burst on, flat, frame 0 till it is gone, then it heals; rifts: flat, from the blow of the blade on, 40 frames. num shade <rx> <ry>: its shadow
from game import *
import shovel as K, shovelload as S, loadhill as Q
from shoveldig import rifts
from himfx_moves import turned_
LUMPS = ('bone', 'rib', 'shin', 'skull', 'board'); CLODS = ((2, 3), (3, 10), (2, 24), (3, 31), (4, 17)); SODS = 3
NAMES = ('heap1', 'heap2', 'heap3', *(f'clod{i}' for i in range(5)), *LUMPS, *(f'sod{i}' for i in range(SODS)), 'skulls1', 'skulls2', 'skulls3', 'spout1', 'spout2', 'spout3', 'gash', 'mouth', 'heave', 'burst', 'stand', 'settle', 'planks', 'settled', 'bare', 'sink', 'bones', 'torn', 'rifts')
ONLY = {n: ('right',) for n in NAMES if n != 'gash'}
def heap(L, n, i):                                   # picture i of a heap n high, round the middle of the blade (spade_moves.py heap_at)
    ang = (i - 4) * 10 if i < 9 else 45 + (i - 9) * 15 if i < 16 else -135 + (i - 16) * 15; q = math.radians(ang); b0, b1 = K.LV[L]['blade']; d = (b0 + b1) / 2 + 1; mx, my = round(math.cos(q) * d), round(math.sin(q) * d)
    return {(x - mx, y - my): c for (x, y), c in K.laden({}, L, ang, .7, n).items()}
def turns(px): return [Frame({'': {((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in px.items()}}, 6) for k in range(4)]
def stage_(level, seed=5): c = Tape(); me = Zombie(c, 88., 50., level, chains=False); c.me = me; c.acts.clear(); c.each.clear(); random.seed(seed); return c, me
def shot(c, t, flat=None): c.t = t; c.recs = []; c.who = 'fx'; [e(c, t) for e in list(c.each)]; return {q: v for r in sorted(c.recs, key=lambda r: (r.z, r.n)) if flat is None or r.flat == flat for q, v in r.px.items()}
def phases(ages, draw, hit='', num=lambda px: ()): return [Frame({'': px}, 2 * (b - a), hit=hit, num=num(px)) for a, b in zip(ages, ages[1:]) for px in (draw(a),) if px]
def gash(f, L):                                      # shovelload.py scoop: from 7 px short of the point to 6 px and more past it; its middle at 0, 0
    c, me = stage_(L, 9); me.ruts = []; r = K.Rut(me, 60, 1.6 + .5 * L); r.seed = 11; [r.add(88 + j, 50) for j in range(-7 - L, 7 + L)]; return phases((0, 36, 40, 44, 48, 52, 56, 60), lambda t: turned_(shot(c, t), f), 'flat')
def spout(L, n): c, me = stage_(L, 3 + n); S.spout(c, 88, 50, 5 + 3 * n + 2 * L, L); return phases((0, 1, 2, 4, 6, 9, 11, 13, 15, 17), lambda t: shot(c, t))
def shade(H): w = H.w * H.wide * min(1, .3 + H.up); return [f'shade {w + 5:.0f} {w * .6 + 3:.0f}']
def hill(L): H = Q.Hill(L, 0, 0); H.up = H.wide = 1; H.c = None; H.left = None; H.on = True; return H
def body(H, ticks=2): return Frame({'': H.whole(0)}, ticks, num=shade(H))
def swell(L, name):
    c, me = stage_(L); s = Q.Swell(c, L, 88, 50); out = []; most = 5 + 1.6 * L + 11 / 16
    if name == 'mouth':
        for i in range(1, 10): s.mouth, s.h = most * i / 9, 6 * i / 9; out.append(Frame({'': shot(c, 0)}))
        return out
    s.mouth = most
    for i in range(15): s.mouth = max(0, s.mouth - 1.4); s.h = 6 + (4 + 2 * L) * EASE['both']((i + 1) / 15); s.crack = max(0, (i - 3) / 11); out.append(Frame({'': shot(c, 0)}))
    out[6].hit = 'shakes'; return out
def planks():                                        # loadhill.py flap: the boards alone, those behind the hill apart
    c, me = stage_(2); H = hill(2); H.X, H.Y = 88, 50; H.c = c; g = Q.flap(c, H); next(g); out = []
    for k in range(18):
        shot(c, k); L = {}
        for r in c.recs: L.setdefault('uplanks' if r.z < 0 and not r.flat else '', {}).update(r.px)
        out.append(Frame(L))
    out[11].hit = 'slam'; out[-1].ticks = 2 * 27; return out
def sink(L):
    H = hill(L); H.loose = True; n = {1: 26, 2: 30, 3: 24}[L]; out = []; u0 = 1
    if L == 2: H.boards = False; u0 = .84
    if L == 3: H.stuck = []
    for i in range(1, n, 2): q = (i + 1) / n; H.up = max(.04, u0 * (1 - q ** 1.4)); H.gone = .8 * q ** 1.5; H.wide = 1 + .06 * q; out.append(body(H, 4))
    return out
def bones(L): H = hill(L); H.up = .04; H.wide = 1.06; H.gone = 1; H.loose = True; H.boards = L != 2; H.stuck = [] if L == 3 else H.stuck; return [Frame({'': {**(H.things(0, True) if L == 2 else {}), **H.rubble(), **H.things(0)}}, 44 if L < 3 else 12)]
def torn(L):
    c, me = stage_(L); H = hill(L); Q.torn(c, 88, 50, H.w, H); out = [Frame({'': shot(c, 0)}, 2, hit='flat')]; H.left = 0; return out + phases((4, 9, 14, 19, 24, 29, 34, 39, 44), lambda t: shot(c, t), 'flat')
def moves(name, f, level):
    n = int(name[-1]) if name[-1].isdigit() else 0; L = level; kind = name.rstrip('0123456789')
    if name in ('skulls1', 'skulls2', 'skulls3', 'bare') and L < 3 or name in ('settle', 'settled', 'planks') and L != 2 or name == 'board' and L < 3 or name == 'clod4' and L < 2: return []
    if kind == 'heap': return [Frame({'': heap(L, n, i)}) for i in range(23)]
    if kind == 'clod': return turns(ink(S.clod(*CLODS[n])))
    if name in LUMPS: return turns(ink(S.grid(S.BONES[name])))
    if kind == 'sod': return turns(Q.sodpx(n, L))
    if kind == 'skulls': return turns(ink(S.grid(Q.SKULLS[n - 1])))
    if kind == 'spout': return spout(L, n)
    if name == 'gash': return gash(f, L)
    if name in ('mouth', 'heave'): return swell(L, name)
    if name == 'planks': return planks()
    if name == 'sink': return sink(L)
    if name == 'bones': return bones(L)
    if name == 'torn': return torn(L)
    if name == 'rifts': c, me = stage_(L, 4); rifts(c, 88, 50, Q.SIZE[L][0] + 13, 6 + L, 40); return phases((0, 1, 2, 3, 24, 28, 31, 34, 37, 40), lambda t: shot(c, t), 'flat')
    H = hill(L)
    if name == 'burst':
        out = []
        for i, (H.wide, H.up) in enumerate(((.62, .75), (.82, 1.24), (.95, 1.34), (1.04, 1.14), (1.1, .9), (1.05, .94), (1.0, 1.04), (1, 1))): H.bones = min(1, .5 + i * .14); out.append(body(H))
        out[1].hit = 'throws'; return out
    if name == 'settle':
        out = []
        for i in range(4): H.up = lerp(1, .84, (i + 1) / 4); out.append(body(H))
        return out
    if name == 'settled': H.up = .84; H.boards = False
    if name == 'bare': H.stuck = []
    return [body(H, 60)]
