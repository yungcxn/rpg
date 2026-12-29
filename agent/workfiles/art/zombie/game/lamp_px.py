# lamp_px.py: pictures of the standing candelabra out of its moves, to port candlelights.py Lamp.draw, streak and tallow.py flame against: python3 lamp_px.py: src/game/art/form/zombie/test_lampstand.txt. a line:
# stand <level> <faces> <tilt> <way> <yaw> <left> <foot goes> <tips> : <foot x,y> : <a trace of its wicks, x,y ..> | .. : <wicks x,y,depth ..> : <x,y,letter> ..; tongue <h> <w> <lean> <frame> <seed> <tones> : <x,y,letter> ..
# and the stand frame by frame, test_lamp_ticks.txt beside system/weapon/Candelabra/Stand.zig: <level> <facing> <move> <frame> : <foot x,y> <tilt>
import math, os, pickle, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import candlelights as CL, scene
from lamp import Stand
from tallow import flame
from game import GAME
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)
F = {(n, f): [k[6][1:] for k in fr] for n, f, fr in pickle.load(open(f'{GAME}/candle_1.pkl', 'rb'))}; out = []; ticks = []; pxs = lambda g: ' '.join(f'{x},{y},{v}' for (x, y), v in sorted(g.items(), key=lambda q: (q[0][1], q[0][0])))
class Rec:
    def __init__(s): s.px = {}
    def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
    def flat(s, c, x, y): pass
class He: lift = 0; f = 1; gap = 0
WANT = dict(walk=(3,), fell=(9, 14, 17, 22), sweep=(12, 16, 20, 26), tear=(3, 12, 16, 19), fellb=(12, 18), ram=(8, 15, 17, 30), halt=(3, 6), land=(0, 6), hurt=(3,))
for L in (1, 2, 3):
    for d in ('right', 'down', 'up'):
        c = scene.Stage(); c.burst = c.rise_ = c.dust = lambda *a, **k: None; me = He(); me.c, me.level, me.dir, me.x, me.y, me.side_ = c, L, d, 88., 60., d; s = Stand(c, me, F['idle', d][0][L - 1]); s.lasty = s.y; c.each.clear()
        for name in ('walk', 'halt', 'fell', 'sweep', 'tear', 'fellb', 'grind', 'tearb', 'ram', 'draw2', 'dash', 'land', 'hurt'):
            me.dir = d
            if name == 'ram': s.left = .34
            if name == 'draw2': s.left = 1
            for i, num in enumerate(F[name, d]):
                s.read(num[L - 1]); s.smear = 4 * (name in ('fell', 'sweep', 'tear') and i > 9); s.tick(); c.t += 1
                if (name == 'halt' or name == 'draw2' and d != 'down') and (i % 2 or i == 0): ticks.append(f'{L} {d} {name} {i} : {s.x - me.x:.4f},{s.y - me.y:.4f} {s.tilt:.4f}')
                e = s.p3(0, 0, CL.H[L]); fw = max(0, e[2] * .5) if abs(s.tilt) > 30 else 0      # two halves the kit rounds apart
                if i in WANT.get(name, ()) and round(s.y + fw) - round(fw) == round(s.y):
                    r = Rec(); s.away = dict.fromkeys(range(8)); CL.Lamp.draw(s, r); s.away = {}; W = s.spots(); T = s.T[-5:] if len(s.T) > 1 else []
                    out.append(f'stand {L} {s.face} {s.tilt:.6g} {s.az % 360:.6g} {s.yaw:.6g} {s.left:.6g} {s.v:.6g} {s.vt:.6g} : {s.x:.8g},{s.y:.8g} : ' + ' | '.join(' '.join(f'{x:.8g},{y:.8g}' for x, y in q) for q in T) + ' : ' + ' '.join(f'{x:.6g},{y:.6g},{z:.6g}' for x, y, z in W) + ' : ' + pxs({(a - round(s.x), b - round(s.y)): v for (a, b), v in r.px.items()}))
            if name == 'fell': s.left = max(.12, s.left - CL.COST)
            if name in ('sweep', 'tear', 'tearb'): s.face = 1; s.left = max(.12, s.left - CL.COST)
out = out[::1 if 'all' in sys.argv else 6]; r = random.Random(5)      # all of them were held against it once, a sixth is kept
for i in range(30): h, w, l, t, seed, tones = round(r.uniform(4, 24), 2), round(r.uniform(1.6, 4.2), 2), round(r.uniform(-.6, .6), 2), r.randrange(300), r.randrange(8), r.choice(('sor', 'Wsr', 'sou')); out.append(f'tongue {h} {w} {l} {t} {seed} {tones} : {pxs(flame(h, w, l, t, tones, seed))}')
for to, L in (('src/game/art/form/zombie/test_lampstand.txt', out), ('src/game/system/weapon/Candelabra/test_stand.txt', ticks)): p = os.path.join(ROOT, to); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w').write('\n'.join(L) + '\n'); print(to, len(L), 'lines', os.path.getsize(p) // 1024, 'KB')
