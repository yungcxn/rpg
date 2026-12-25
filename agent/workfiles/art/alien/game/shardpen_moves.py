# shardpen_moves.py: what the game draws of the Shard px by px. python3 game/shardpen_moves.py -> scratch/alien/shardpen2/pen.txt: a line a case, <rule> <level> <inputs as key=value> px <x0,y0,w,rows by />, '.' is empty.
# all is made of one stroke, metal_scale.fish(x, y, angle, length, turn, width): a sickle, 'W' where it is edge on or at its point, 'y' its upper, 'b' its lower half, 'n' its dark side; a group is inked once (k round it).
# RULES (t is a frame of 2 ticks; soft, noise2, curve, EASE of the kit; angles in degrees, y down)
#  scale    one stroke by itself.
#  school   shape j of the ones he holds in reserve (level 2: one, 3: two, half a round apart) goes round him: w = tau t / 120 + pi j (t the clock that never starts anew), at -8 f + 24 cos w, -12 + 8.5 sin w, before him while sin w > 0;
#           eight darts of 7x2 px (SCHOOL_ gives six places round its middle, one follows .8 behind), angle along the way. f eases with .2 a frame as he turns; it trails his speed by at most 9 px.
#  swim     level 3, while he holds nothing in reserve: 22 scales in three lanes stream from his hip out behind him, up behind his shoulders and down his arm into his hand, all he needs is in the num line swim.
#           round = 48 frames, beat = t / 6: scale k of m in lane r has gone q = (k + beat / 8) / m of the way, eased 1 - (1 - q)^1.7, first at LO_ of it; the way is curve(WAY_, his hand), bent as he leans, sinks, drags.
#           two pictures: under (what passes behind him and all outlines) is drawn before him, over (what passes before him, no outline) after him, but for the px of his head (HEAD_, its corner in the line).
#  mote     thrown with vx vy vu: v *= .92, vu -= .2 (least -1.1), x += .45 sin(.45 t + seed); it lies 3 + seed % 5 frames, then swims to his feet, +.45 a frame, at most 5.5; length 3.6, from level 2 on 4.4.
#  smear    the blade's last seven places (root x y, angle, length, struck); in between by .8 px of its tip; an age of 5 frames; every 4.2 px of the arc a row of up to 6 scales; its head one bright crescent.
#           cut below y = 1 + 5 soft(x, 0, 4), the grass, but from the front, where the blade strikes down past his feet: whole. lay it out in a grid once (at most 160 x 130), ink it, leave out what he covers, draw rows of one letter.
#  stream   learning: 13 + 3 level scales run from his palm in a bow over the foe to the row that is being laid.
#  settle   the metal climbs over the foe's own picture: rows of 3 px from the feet up, row r shows once k (h + 5) > 3 r + 2.4 noise; its first 2.5 px 'W', to 5 'y', then plated (cast). k goes 0..1 in 9 frames.
#           any picture will do: input rows are the mob's, the output laid over it at the same place. up=1: all scales along its outline stand (stand), two frames.
#  slide    it slips off as one: the same picture plated, laid to his side by off (15 px, big 20) from the head down within 12 frames; at .46 it falls into scales, 4x3 px each, that fly to his hand (order by x, then y).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from game import *
import scene, random, functools, alien, shard, metal_scale as ms, body_scale as bs, shard_moves as sm
from scene import noise2
SCHOOL_, ROUND, REACH, MIDDLE = ms.SCHOOL, 120, (24, 8.5), (-8, -12); OUT = os.path.join(ROOT, 'agent/scratch/alien/shardpen2/pen.txt')
D = bs.D; WAY_ = {f: D.WAY[f][:5] for f in ('right', 'down')}; WAY_['down'] += [(31, 19, 0), (36, 21, 0)]; LANES_ = dict(right=((-2.4, 6), (0, 10), (2.4, 6)), down=((-2.4, 6), (0, 10), (2.4, 6)), up=((-3, 4), (0, 10), (3, 4))); LO_ = dict(right=(.4, 0, .25), up=(.52, 0, .06))
@functools.lru_cache(maxsize=None)
def head_(f): c = Tape(); me = sm.make(c, 88.0, 50.0, 3, f); me.cell(); H = bs.STATE['head']; x, y = me.head_; return frozenset((a - x, b - y) for a, b in H)
def swim(t, f, lean, sink, drag, away, hx, hy, headx, heady):
    A, Z = bs.shoal(3, f, scene.P(lean=lean, sink=sink), t, dict(holds=True, drag=drag, away=away, hand=(hx, hy), stream=[(-1, -26, 0), (hx * .6, hy - 8, 0), (hx - 1, hy - 1, 1)] if f == 'right' else None)); H = head_(f)
    return {**ink(A), **{q: c for q, c in ink(Z).items() if q not in Z}}, {q: c for q, c in Z.items() if (q[0] - headx, q[1] - heady) not in H}
def rows(px): x0, x1 = min(x for x, _ in px), max(x for x, _ in px); y0, y1 = min(y for _, y in px), max(y for _, y in px); return f'{x0},{y0},{x1 - x0 + 1},' + '/'.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1))
def settled(px, level, t, k, up=False):              # metal_scale.learn's skin, over any picture (px round its feet)
    y1 = max(y for _, y in px); h = max(1, y1 - min(y for _, y in px)); full = ms.cast(px, level, t); out = {}
    for (x, y), v in full.items():
        r = (y1 - y) // 3; d = k * (h + 5) - (r * 3 + 2.4 * noise2((x + r % 2) // 3, r))
        if d > 0: out[x, y] = 'k' if v == 'k' else 'W' if d < 2.5 else 'y' if d < 5 else v
    return {**ms.stand(px, level, t, 1, 1.1), **out} if up else out
def scales():
    R = random.Random(3)
    for i in range(48): a = [round(R.uniform(-9, 9), 2), round(R.uniform(-9, 9), 2), R.randrange(0, 360, 7), R.choice((3.6, 4.4, 4.6, 5.5, 5.8, 6.4)), round(R.uniform(0, 6.2), 2), R.choice((1.2, 1.4, 1.5, 1.6))]; px = {}; ms.fish(px, *a); yield 'scale', 0, dict(zip(('x', 'y', 'angle', 'length', 'turn', 'width'), a)), ink(px)
def film_(script, level, f, names, shape='home', know=()):
    """each frame's drawn things of these names, px round his feet"""
    out = []; c = Tape(); me = sm.make(c, 88.0, 50.0, level, f, shape, know); c.me = me; done = [0]
    def whole(): yield from script(me); done[0] = 1
    c.scripts.append(whole())
    while not done[0]: c.step(); c.t += 1; out.append((me, [r for r in c.shoot() if r.name in names]))
    return out
def cases():
    yield from scales()
    for f in FACINGS:
        for n in ('idle', 'walk', 'run', 'dodge', 'light1', 'heavy', 'learn'):
            for i, k in enumerate(sm.moves(n, f, 3)):
                q = next((v.split()[3:] for v in k.num if v[:5] == 'swim '), None)
                if q and i % 8 == 3:
                    v = dict(zip(('lean', 'sink', 'drag', 'away', 'handx', 'handy', 'headx', 'heady'), map(float, q)))
                    for w, px in zip(('under', 'over'), swim(i, f, *v.values())): px and (yield 'swim', 3, dict(t=i, facing=f, **{a: f'{b:g}' for a, b in v.items()}, lay=w), px)
    for level, know in ((2, ('crab',)), (3, ('crab', 'grazer'))):
        def s(me): me.shown_ = False; yield from sm.rest(me, 115)
        for i, (me, R) in enumerate(film_(s, level, 'right', ('schools.<locals>.d',), 'ogre', know)):
            if i > 27 and i % 9 == 0:
                for j, r in enumerate(R): yield 'school', level, dict(t=25 + sm.START + i, j=j, before=int(r.z > 0)), r.px
    for level in (1, 2, 3):
        for f in FACINGS:
            got = []
            def s(me): me.c.metal.motes = []; me.deed = True; yield from sm.hew(0)(me)
            c = Tape(); me = sm.make(c, 88.0, 50.0, level, f); c.me = me; g = s(me); c.scripts.append(g); m = me.c.metal; m.shed = lambda *a, **k: None
            for i in range(20):
                c.step(); c.t += 1; W = [tuple(round(v, 2) if isinstance(v, float) else v for v in (q[0] - round(me.x), *q[1:4], int(bool(q[5])))) for q in m.way]; R = [r for r in c.shoot() if r.name == 'draw']
                if R: yield 'smear', level, dict(t=c.t, facing=f, way=';'.join(','.join(map(str, q)) for q in W)), {q: v for r in R for q, v in r.px.items()}
    for i in range(4):
        random.seed(i); m = ms.Mote(1 + i % 3, 20.0, 0.0, 14.0, 1.6 - i, .3, 1.5); a = f'{m.vx:.2f},{m.vy:.2f},{m.vu:.2f}'; seed = m.seed; me = type('Me', (), dict(x=0.0, y=0.0, f=1))
        for t in range(1, 60):
            m.step(me)
            if m.t >= m.life: break
            if t % 6 == 1: got = []; m.draw(type('Sc', (), dict(put=lambda s, cell, x, y, lift=0, **k: got.append({(q[0] + round(x), q[1] + round(y) - round(lift)): v for q, v in cell.px.items()})))()); yield 'mote', m.lv, dict(t=t, seed=seed, at='20,0,14', go=a), got[0]
    for kind in shard.CAST_:
        px = shard.cellof(kind).px; plain = {q: v for q, v in px.items()}; yield 'mob', 0, dict(kind=kind), plain
        for level in (1, 2, 3):
            for k in (.33, .78): yield 'settle', level, dict(kind=kind, t=100, k=k, up=0), settled(plain, level, 100, k)
        yield 'settle', 2, dict(kind=kind, t=110, k=1, up=1), settled(plain, 2, 110, 1, True)
    for level in (1, 2, 3):
        for f in ('right',):
            c = Tape(); me = sm.make(c, 88.0, 50.0, level, f); c.me = me; q = shard.Mob(c, me.x + 44, me.y, 'crab', 'left'); c.scripts.append(ms.learn(c, me, me.c.metal, q)); m = c.metal; m.shed = lambda *a, **k: None
            for i in range(29):
                c.step(); c.t += 1; h = me.hand()
                skin = next((o for o in q.over if o.__name__ == 'skin'), None)
                if skin: v = dict(zip(skin.__code__.co_freevars, (z.cell_contents for z in skin.__closure__))); o, q.over = q.over, []; base = q.cell().px; q.over = o; assert skin(q) == settled(base, level, c.t, v['st']['k'], v['st'].get('up')), 'the rule is not the film'
                for r in c.shoot():
                    if r.name in ('learn.<locals>.stream', 'learn.<locals>.double') and i % 2: yield r.name.split('.')[-1].replace('double', 'slide'), level, dict(t=i, clock=c.t, foe='crab', gap=round(q.x - me.x), hand=f'{h[0]:.0f},{h[1]:.0f}'), r.px
def main():
    N = {}; most = {}; L = [f'const {k} {v}' for k, v in dict(school=SCHOOL_, round=ROUND, reach=REACH, middle=MIDDLE, pitch=ms.PITCH, size=ms.SIZE, light='46 px a wave, a row of 4.6 px each 6 frames', **{f'way_{f}': [(x - bs.CX, y - bs.FEET) for x, y, _ in w] for f, w in WAY_.items()}, **{f'lanes_{f}': v for f, v in LANES_.items()}, lo_right_down=LO_['right'], lo_up=LO_['up'], **{f'head_{f}': rows(dict.fromkeys(head_(f), 'n')) for f in FACINGS}).items()]
    for rule, level, a, px in cases(): N[rule] = N.get(rule, 0) + 1; most[rule] = max(most.get(rule, 0), len(px)); L.append(f'{rule} {level} ' + ' '.join(f'{k}={v}' for k, v in a.items()) + ' px ' + rows(px))
    open(OUT, 'w').write('\n'.join(L) + '\n'); print('cases', N); print('most px', most, os.path.getsize(OUT) // 1024, 'KB')
if __name__ == '__main__': main()
