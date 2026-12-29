# hanged_ticks.py: frames of the hanged one and of the nooses out of the picked scenes (gallowsmix.py), before and after, to port gallows.py Hung.tick and gallowsroom.py Line.tick against:
# python3 hanged_ticks.py: src/game/system/weapon/Gallows/test_hanged.txt. a line: who, its level, what it was told, then x,y,z of each place before, the frame before that, after, the frame before that
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import gallows as G, gallowsroom as O, gallowsmix as M
from scene import ROOT
out = []; seen = dict(dead=0, noose=0); kinds = {}
flat = lambda v: ' '.join(f'{e:.6g}' for e in v)
def three(p): return flat(p) if p else '-'
def names(L, n):                                      # the order the game keeps them in
    out = [f'r{i}' for i in range(n + 1)] + ['hip'] + [k + q for q in 'lr' for k in 'ehkf']
    return out + ([k + str(i) for k in 'dtqz' for i in range(3)] if L == 2 else [f'c{i}' for i in range(1, 6)] if L == 3 else [])
def places(N, ks): return ' '.join(flat(N[k]) for k in ks)
hung, line = G.Hung.tick, O.Line.tick
def kept(who, kind):                                  # each way it is told, twice
    seen[who] += 1; k = who, *kind; kinds[k] = kinds.get(k, 0) + 1; return kinds[k] in (3, 40)
def dead(s, hook):
    hands = [(s.hands or {}).get(q) or s.grab for q in 'lr']; keep = kept('dead', (s.L, s.wild > 0, bool(s.hands), bool(s.grab), bool(s.pin), s.reel > 1.2)); ks = names(s.L, s.n)
    if keep: a = f'dead : {s.L} : {s.c.t} {s.reel:.6g} {s.wild:.6g} : {three(hook)} : {three(s.pin)} : {three(hands[0])} : {three(hands[1])} : {places(s.N, ks)} : {places(s.O, ks)}'
    hung(s, hook)
    if keep: out.append(f'{a} : {places(s.N, ks)} : {places(s.O, ks)}')
def noose(s):
    if s.gone or s.hide: return line(s)
    f = s.f; keep = kept('noose', (s.L, f is not None, bool(s.aim), s.me.swinging, bool(f and f.big))); hook = s.ga.hook(s.v); big = f and f.big
    if keep: a = f'noose : {s.L} : {s.c.t} {s.long * s.reel:.6g} {s.v} {s.kick} {int(s.me.swinging)} {int(big or 0)} {f.high * 1.5 if f else -1:.6g} : {three(hook)} : {three(s.aim)} : ' + (three([f.x + 9 * f.f, f.y / G.D + 1, f.high * 1.5]) if big else '-') + f' : {" ".join(map(flat, s.p))} : {" ".join(map(flat, s.o))}'
    line(s)
    if keep: out.append(f'{a} : {" ".join(map(flat, s.p))} : {" ".join(map(flat, s.o))}')
if __name__ == "__main__": G.Hung.tick, O.Line.tick = dead, noose
for name, scene in M.SCENES.items() if __name__ == "__main__" else ():
    for L in M.LEVELS.get(name, (1, 2, 3)): scene(L)
if __name__ == "__main__": to = os.path.join(ROOT, 'src/game/system/weapon/Gallows/test_hanged.txt'); open(to, 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines', os.path.getsize(to) // 1024, 'KB', seen, len(kinds), 'ways')
