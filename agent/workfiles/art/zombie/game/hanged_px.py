# hanged_px.py: pictures of the hanged one and of the nooses out of the picked scenes (gallowsmix.py), to port gallows.py Hung.px and gallowsroom.py Line.draw against:
# python3 hanged_px.py: src/game/art/form/zombie/test_hanged.txt. a line: dead <level> <looks> <awake> <lead> <hands at something> <frame> : <x,y of each place, px of the view round its middle> : <x,y,letter> ..;
# noose <level> <open> : <x,y of each place round him> : <x,y,letter> ..
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import gallows as G, gallowsroom as O, gallowsmix as M
from hanged_ticks import names, ROOT
D = G.D; out = []; kinds = {}; hung, line = G.Hung.px, O.Line.draw
pts = lambda v: ' '.join(f'{x:.6g},{y:.6g}' for x, y in v); pxs = lambda g: ' '.join(f'{x},{y},{v}' for (x, y), v in sorted(g.items()))
def kept(*k): kinds[k] = kinds.get(k, 0) + 1; return kinds[k] in (2, 30)
def dead(s, X0, Y0, rope=True):
    g = hung(s, X0, Y0, rope); busy = bool(s.grab or s.hands)
    if kept('dead', s.L, s.look, s.awake > .45, s.lead > .5, busy) and all(-90 < x < 90 and -115 < y < 50 for x, y in g):
        out.append(f'dead {s.L} {s.look} {s.awake:.6g} {s.lead:.6g} {int(busy)} {s.t} : ' + pts((s.N[k][0] - X0, s.N[k][1] * D - s.N[k][2] - Y0) for k in names(s.L, s.n)) + f' : {pxs(g)}')
    return g
def noose(s, sc):
    if s.gone or s.hide or not kept('noose', s.L, s.open > .1, bool(s.f), round(s.open * 2)): return line(s, sc)
    got = []; put = sc.put; sc.put = lambda c, *a, **k: (got.append(c), put(c, *a, **k)); line(s, sc); sc.put = put; m = s.me; g = got[0].px
    if all(-90 < x < 90 and -115 < y < 50 for x, y in g): out.append(f'noose {s.L} {s.open if s.open > .1 else 0:.6g} : ' + pts((p[0] - round(m.x), p[1] * D - p[2] - round(m.y)) for p in s.p) + f' : {pxs(g)}')
if __name__ == '__main__':
    G.Hung.px, O.Line.draw = dead, noose
    for name, scene in M.SCENES.items():
        for L in M.LEVELS.get(name, (1, 2, 3)): scene(L)
    to = os.path.join(ROOT, 'src/game/art/form/zombie/test_hanged.txt'); open(to, 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines', os.path.getsize(to) // 1024, 'KB', kinds)
