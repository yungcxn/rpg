"""gait: his moves without a weapon, three levels, facing down, up and right (left mirrors right): moves(name, facing, level) -> [Frame ..]
a move is a row of keys: what differs from rest, in px of the grown one: hip chest head (x ahead, y down), wing 1 spread .. -1 swept back, tail up, swing, mane, sway turn rump (front and back only, to the side), legs {hn hf fn ff: (ahead, up)}; near is his right
1 a whelp: scurries, bounces, his wings flutter along; 2 half grown: steps high, all leg; 3 a young adult: stalks, head low before heavy shoulders"""
import copy, back
from back import *
detail.choose('seams')

FACINGS = ('down', 'up', 'right'); NAMES = ('idle', 'walk', 'run', 'lunge', 'land', 'halt', 'hurt', 'sinks', 'tired', 'rises')
PACE = {'walk': .95, 'run': 1.8}                     # px a tick
SWEPT = {1: [(-9, -21), (-23, -19), (-22, -14), (-17, -10)], 2: [(-13, -20), (-31, -20), (-30, -14), (-24, -9)], 3: [(-14, -20), (-32, -21), (-32, -14), (-26, -9)]}
SHUT = {1: [(10, -21), (16, -13), (15, -8), (12, -6)], 2: [(12, -22), (18, -11), (17, -6), (13, -4)], 3: [(13, -26), (19, -13), (18, -7), (14, -4)]}
HANGS = {1: [(-9, -18), (-19, -8), (-16, -3), (-12, -1)], 2: [(-12, -16), (-25, -7), (-22, -2), (-16, -1)], 3: [(-14, -16), (-27, -7), (-25, -2), (-18, -1)]}
HANGS_FRONT = {1: [(13, -17), (20, -8), (18, -3), (14, -1)], 2: [(15, -17), (24, -7), (21, -2), (16, -1)], 3: [(17, -21), (25, -8), (22, -2), (17, -1)]}
REST = dict(hip=(0, 0), chest=(0, 0), head=(0, 0), wing=0., flap=0., hang=0., tail=0., swing=0., mane=0., sway=0., turn=0., rump=0., hn=(0, 0), hf=(0, 0), fn=(0, 0), ff=(0, 0), lift=0., hot=0., grin=0., fly=0., beat=0., trail=0., bank=0.)
class Frame:
    """m: the pose's numbers, ticks of 1/60 s, go: px he went ahead, hit: what lands on this frame"""
    def __init__(s, m, ticks=2, go=0., hit=''): s.m, s.ticks, s.go, s.hit = {**REST, **m}, ticks, go, hit
def add(p, *v): return (p[0] + sum(a[0] for a in v), p[1] + sum(a[1] for a in v), *p[2:])
def part(v, k): return v[0] * k, v[1] * k
def wings(rest, m, up, back_, hangs, near):
    W = [rest['wrist'], *rest['tips']]; w = m['wing']; W = blend(W, [up['wrist'], *up['tips']], w) if w > 0 else blend(W, back_, -w * near); return blend(W, hangs, m['hang']) if m['hang'] else W
# wings in the air, from the shoulder: raised, level, pressed down; wrist, then the three blades. side: near and far wing, front: his left half
AIR = {'near': ([(-2, -16), (-5, -42), (-19, -38), (-26, -25)], [(3, 1), (-7, 20), (-20, 16), (-27, 4)], [(8, 7), (8, 30), (-4, 29), (-14, 20)]),
       'far': ([(6, -15), (9, -39), (-4, -38), (-14, -27)], [(7, -11), (1, -33), (-12, -31), (-22, -19)], [(11, 2), (17, 22), (8, 22), (-1, 15)]),
       'half': ([(8, -14), (13, -35), (23, -29), (27, -17)], [(13, -6), (33, -9), (31, 2), (21, 8)], [(11, 5), (23, 20), (16, 24), (8, 21)])}
SPAN = {1: .74, 2: .98, 3: 1}
def aloft(which, root, m, lv, bank=0.):
    """beat 1 raised .. -1 pressed down; the blades come after the wrist by trail"""
    up, flat_, low = AIR[which]; at = lambda i, b: mix(flat_[i], up[i], b) if b > 0 else mix(flat_[i], low[i], -b); b = m['beat'] + bank; held = lambda v: max(-1., min(1., v))
    return [add(root, part(at(i, held(b + (m['trail'] if i else 0))), SPAN[lv])) for i in range(4)]
def built(m, lv, side):
    R = copy.deepcopy((SIDE if side else FRONT)[lv]['rest']); U = {**R, **(SIDE if side else FRONT)[lv]['up']}; hip, chest, head = m['hip'], m['chest'], m['head']; mid = part(add(hip, chest), .5)
    W = wings(R, m, U, (SWEPT if side else SHUT)[lv], (HANGS if side else HANGS_FRONT)[lv], 1 if side else .55); o = dict(R); o['mane'] = R['mane'] + m['mane']; o['legs'] = {n: m[n] for n in ('hn', 'hf', 'fn', 'ff')}; o['hip'] = hip
    if side:
        t = R['trunk']; n = R['neck']; o['trunk'] = [add(t[0], hip), add(t[1], mid), add(t[2], chest)]; o['neck'] = [add(n[0], chest), add(n[1], chest, part(head, .5)), add(n[2], chest, head)]; o['head'] = add(R['head'], chest, head); o['horn'] = [add(h, chest, head) for h in R['horn']]
        o['root'] = add(R['root'], mid); W = [add(w, mid, (0, m['flap'] * (i > 0) * (1.2 - i * .25))) for i, w in enumerate(W)]
        if m['fly']: near = W; W = blend(W, aloft('near', o['root'], m, lv, m['bank']), m['fly']); o['off_wing'] = blend([add(near[0], (4, -1))] + [add(w, (5, -2)) for w in near[1:]], aloft('far', add(o['root'], (1, -2)), m, lv, -m['bank']), m['fly'])
        T = blend(R['tail'], U['tail'], m['tail']) if m['tail'] > 0 else [(x, y - m['tail'] * i * 1.2, r) for i, (x, y, r) in enumerate(R['tail'])]; o['tail'] = [add(v, part(hip, 1 - i / 5), (0, m['swing'] * i * i / 12)) for i, v in enumerate(T)]
    else:
        y = chest[1]; o['sh'] = add(R['sh'], (0, y)); o['head'] = R['head'] + y + head[1] + head[0] * .4; W = [add(w, (0, y + m['flap'] * (i > 0) * (1.2 - i * .25))) for i, w in enumerate(W)]
        if m['fly']: W = blend(W, aloft('half', add(o['sh'][:2], (0, -2)), m, lv), m['fly'])
        o['tail'] = [add(v, (m['swing'] * i * i / 9, hip[1] * (1 - i / 4) - m['tail'] * i)) for i, v in enumerate(R['tail'])]; o['lean'], o['turn'], o['rump'], o['swing'], o['up'], o['ahead'] = m['sway'], m['turn'], m['rump'], m['swing'], m['tail'], head[0]
    o['wrist'], *o['tips'] = W; o['broad'] = 1 + .35 * m['fly']; return o
def drawn_at(m, lv, facing, breath=(0, 0)):
    """px {(x, y): letter} of him on this frame, feet at 0"""
    side = facing in ('right', 'left'); q = types.SimpleNamespace(lv=lv, side=side, back=facing == 'up', t=0, b=breath[0], h=breath[1], s=1, wag=0., hot=m['hot'], grin=m['grin'] > .5, at=built(m, lv, side)); px = {}; detail.body(px, q)
    for p in [p for p in px if p[1] > (1 if side else 7) + m['lift'] * (m['fly'] > 0 or m['wing'] < -.5 and m['tail'] > .9)]: del px[p]
    close(px); return {(-x, y): c for (x, y), c in px.items()} if facing == 'left' else px

def between(a, b, k): return {n: mix(a[n], b[n], k) for n in a}
def keyed(rows):
    """rows (frame, numbers, how it gets there) -> one set of numbers a frame, up to the last row's frame"""
    rows = [(f, {**REST, **m}, how) for f, m, how in rows]; out = []
    for (f, a, _), (g, b, how) in zip(rows, rows[1:]): out += [between(a, b, how(t, f, g)) for t in range(f, g)]
    return out
def tread(u, stand, reach, high):
    """a foot at u of its round: stands and is carried back under him, then swings ahead"""
    u %= 1
    if u < stand: return reach * (1 - 2 * u / stand), 0.
    v = (u - stand) / (1 - stand); return reach * (2 * ease(v, 0, 1) - 1), high * math.sin(math.pi * v ** .85)
WALK = {1: 10, 2: 12, 3: 14}; RUN = {1: 8, 2: 10, 3: 11}      # frames of 2 ticks a round
def reach(name, lv, stand): return PACE[name] * 2 * {'walk': WALK, 'run': RUN}[name][lv] * stand / 2 / red.AGE[lv][0]
def walk(lv):
    n = WALK[lv]; out = []; A = reach('walk', lv, .64)
    for i in range(n):
        u = i / n; s = lambda k, at=0.: math.sin(math.tau * (u * k + at)); F = {f: tread(u - at, .64, A, (4, 4.6, 3.2)[lv - 1]) for f, at in (('hn', 0), ('fn', .25), ('hf', .5), ('ff', .75))}
        m = [dict(hip=(0, .7 * s(2)), chest=(0, .9 * s(2, .3)), head=(.8 * s(2, .1), 1.3 * s(2, .55)), wing=.12 + .16 * s(2, .2), flap=1.6 * s(2, .1), tail=.35 + .1 * s(2), sway=.7 * s(1, .05), turn=1.2 * s(1, .12)),
             dict(hip=(0, .8 * s(2)), chest=(0, .9 * s(2, .3)), head=(1 + s(2, .15), 1 + .9 * s(2, .6)), wing=-.15, flap=1.2 * s(2, .05), tail=.15, sway=.9 * s(1, .05), turn=1.3 * s(1, .16)),
             dict(hip=(0, 1 * s(2)), chest=(1, 1.3 + 1.1 * s(2, .3)), head=(2.5 + .8 * s(2, .1), 3 + .8 * s(2, .55)), wing=-.25, flap=1.3 * s(2, 0), mane=.12 * s(2, .2), tail=0., sway=1.3 * s(1, .05), turn=1.6 * s(1, .2))][lv - 1]
        m.update(F, rump=-m['sway'] * .9, swing=2.6 * s(1, .3), hot=.75 * s(2, .3)); out.append(Frame(m, 2, PACE['walk'] * 2, 'step' if i in (round(n * .25), round(n * .75) % n) else ''))
    return out
def run(lv):
    n = RUN[lv]; out = []; A = min(9.5, reach('run', lv, .42)); up = (3, 3, 2)[lv - 1]
    for i in range(n):
        u = i / n; s = lambda k, at=0.: math.sin(math.tau * (u * k + at)); F = {f: tread(u - at, .42, A, (5, 5.5, 5)[lv - 1]) for f, at in (('ff', 0), ('fn', .13), ('hn', .52), ('hf', .64))}
        gather = s(1, -.08); m = dict(hip=(1.4 * gather, 1 + 1.9 * s(1, .42)), chest=(1.2 - 1.2 * gather, .6 + 2 * s(1, -.02)), head=(2.5 - 1.6 * gather, 3 - 2.2 * s(1, .12)), tail=.35 + .3 * s(1, .3), swing=1.6 * s(1, .1), mane=(0, -.35, .1)[lv - 1] + .12 * s(1), hot=1.2 + .6 * s(1), lift=up * max(0, math.sin(math.tau * (u - .22) * 1.6)) if .22 < u < .53 else 0)
        m.update([dict(wing=.35 + .45 * s(2, .1), flap=3 * s(2, 0)), dict(wing=-.45 + .25 * s(1, .2), flap=2.2 * s(1, .1)), dict(wing=-.75 + .15 * s(1, .2), flap=2 * s(1, .1))][lv - 1]); m.update(F, sway=.6 * s(1), turn=.8 * s(1, .1), rump=-.8 * s(1)); out.append(Frame(m, 2, PACE['run'] * 2, 'step' if i in (0, round(n * .55)) else ''))
    return out
def idle(lv):
    out = []
    for i in range(48):
        s = lambda k, at=0.: math.sin(math.tau * (i / 48 * k + at)); out.append(Frame(dict(swing=1.3 * s(1), flap=.5 * s(1, .2) * (lv == 3) + .4, tail=.0, hot=s(2), turn=0), 2)); out[-1].breath = int(s(1) > .1), int(s(1, -.09) > .1)
    return out
COIL = dict(hip=(-1.5, 3.2), chest=(-3, 4), head=(-3, 1), wing=.35, tail=.2, mane=.1, hot=1, fn=(1, 0), ff=(1, 0), hn=(1, 0), hf=(1, 0))
FLUNG = dict(hip=(0, -.5), chest=(4, 1), head=(5, 3.5), wing=-1, tail=.45, mane=.3, hot=2, grin=1, lift=4, fn=(10, 5), ff=(9, 4), hn=(-10, 2), hf=(-9, 1))
STRUCK = dict(hip=(1, -1.2), chest=(2, 4.2), head=(3, 4), wing=-.35, tail=.8, mane=.35, hot=2, grin=1, fn=(5, 0), ff=(4, 0), hn=(-3, 3), hf=(-2, 2))
SETTLE = dict(hip=(0, 1.2), chest=(0, .8), head=(1, 0), wing=.15, tail=.2, hot=1)
def lunge(lv):
    """low and straight ahead, jaws first; no roll: his weight does it. 1 tips over his own nose, 3 throws his wings once"""
    low = dict(mane=(0, -.35, .2)[lv - 1]); top = {**FLUNG, **low, **(dict(wing=.7, head=(4, 1), lift=5) if lv == 1 else {})}; down = {**STRUCK, **low, **(dict(hip=(2, -3), tail=1, head=(3, 5.5)) if lv == 1 else {})}; off = {**top, 'hip': (-1, 1.5), 'chest': (3, -2.5), 'head': (4, 1), 'lift': 2.5, 'tail': .1, 'fn': (6, 7), 'ff': (4, 6), 'hn': (-8, 0), 'hf': (-9, 0)}; dive = {**top, 'hip': (1, -1.5), 'chest': (4, 2.5), 'lift': 2.5, 'tail': .75, 'fn': (9, 1), 'ff': (7, 1), 'hn': (-7, 5), 'hf': (-9, 4)}; wide = {**COIL, 'wing': (.6, .8, 1)[lv - 1], 'chest': (-1, 3)}
    far = {1: 40, 2: 48, 3: 52}[lv]; M = keyed([(0, COIL, ease), (2, COIL, ease), (3, wide, ease), (6, off, ease), (8, top, ease), (10, dive, ease), (12, down, ease), (13, down, ease), (17, SETTLE, ease), (19, {}, ease)]); G = [0, 0, .02, .06, .11, .16, .17, .15, .12, .09, .06, .04, .02]
    return [Frame(m, 2, far * (G[i] if i < len(G) else 0), {5: 'go', 11: 'land'}.get(i, '')) for i, m in enumerate(M)]
def land(lv): return [Frame(m, 2, 0, 'land' if i == 0 else '') for i, m in enumerate(keyed([(0, dict(hip=(0, 3), chest=(0, 5), head=(1, 3), wing=.9, flap=-2, tail=.7, mane=(.3, -.5, .3)[lv - 1], hot=1.5), ease), (2, dict(hip=(0, 3.4), chest=(0, 4.6), head=(1, 3.5), wing=.6, flap=2, tail=.2, mane=(0, -.5, 0)[lv - 1], hot=1), snap), (8, {}, ease)]))]
def halt(lv):
    """forefeet braced, wings thrown open against the air, the tail comes over late"""
    B = dict(hip=(1, 2.6), chest=(-2.5, .5), head=(-2, -1.5), wing=1, flap=-1, tail=0, hot=1, fn=(6, 0), ff=(7, 0), hn=(3, 0), hf=(4, 0)); G = [3, 2.6, 2, 1.5, 1, .6, .3]
    return [Frame(m, 2, G[i] if i < len(G) else 0, 'skid' if i < 6 else '') for i, m in enumerate(keyed([(0, between({**REST, **run(lv)[0].m}, {**REST, **B}, .3), ease), (3, B, ease), (6, dict(B, tail=.9, flap=1), ease), (10, dict(B, wing=.3, tail=.5, fn=(2, 0), ff=(3, 0), hn=(1, 0), hf=(1, 0), chest=(0, 1), head=(0, 1)), ease), (14, {}, ease)]))]
def hurt(lv):
    B = dict(hip=(-1, 1.5), chest=(-3.5, -1), head=(-4, -3.5), wing=.75, flap=-2, tail=.8, mane=.4, grin=1, hot=2, fn=(3, 3), ff=(1, 0), hn=(0, 0)); G = [-2.4, -2, -1.2, -.7, -.3]
    return [Frame(m, 2, G[i] if i < len(G) else 0) for i, m in enumerate(keyed([(0, dict(B, chest=(-2, 0)), ease), (2, B, snap), (4, B, ease), (8, dict(hip=(0, 1.5), chest=(0, 2), head=(1, 2.5), wing=.2, tail=.2, hot=.6), ease), (13, {}, ease)]))]
def tired(lv):
    """his wings lie on the ground, he pants, the seams swell with every breath"""
    out = []
    for i in range(14):
        k = .5 - .5 * math.cos(math.tau * i / 14); out.append(Frame(dict(hip=(0, 1.6 - .3 * k), chest=(0, 3 - 1.2 * k), head=(3, (7, 9, 7)[lv - 1] - 1.4 * k), hang=.92 - .1 * k, tail=-.4, mane=(0, -.95, -.5)[lv - 1], grin=k > .3, hot=2 * k - .4), 4))
    return out
def sinks(lv): return [Frame(m, 2) for m in keyed([(0, {}, ease), (9, tired(lv)[0].m, ease)])[1:]]
def rises(lv): return [Frame(m, 2) for m in keyed([(0, tired(lv)[0].m, ease), (9, {}, ease)])]
def moves(name, lv): return globals()[name](lv)
def cell(k, lv, facing): return drawn_at(k.m, lv, facing, getattr(k, 'breath', (0, 0)))
def one(job): name, i, lv, facing = job; return cell(moves(name, lv)[i], lv, facing)
def sheet(names, lv, facing, frames=None, out='agent/scratch/dragon/gait.png', k=3, w=84, h=66, cols=8):
    """a row a move, the frames spread over it, on the grass"""
    from multiprocessing import get_context
    jobs = []
    for n in names: N = len(moves(n, lv)); F = frames or [round(j * N / cols) for j in range(cols)]; jobs += [(n, min(f, N - 1), lv, facing) for f in F]
    cols = len(jobs) // len(names); got = get_context('fork').Pool(8).map(one, jobs, 1); o = Image.new('RGB', (cols * w, len(names) * h), RGB['l'][:3])
    for j, (job, px) in enumerate(zip(jobs, got)):
        up = round(moves(job[0], lv)[job[1]].m['lift']); x0, y0 = j % cols * w + w // 2 - (0 if facing != 'right' else -3), j // cols * h + h - 9
        for (x, y), c in px.items():
            if 0 <= x0 + x < o.width and 0 <= y0 + y - up < o.height: o.putpixel((x0 + x, y0 + y - up), RGB[c][:3])
    o.resize((o.width * k, o.height * k), 0).save(f'{ROOT}/{out}'); print(out, o.size)
if __name__ == '__main__':
    a = sys.argv[1:]; sheet(a[0].split(','), int(a[1]), a[2], [int(v) for v in a[3].split(',')] if len(a) > 3 and a[3] != '-' else None, *a[4:5])
