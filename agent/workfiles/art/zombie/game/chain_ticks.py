#!/usr/bin/env python3
# python3 chain_ticks.py: src/game/system/form/zombie/Chains/test_drag.txt, his two chains by bodies/chain.py as the game's Chains has them. he stands, runs right, turns, goes down, up his
# own way, lurches left, stands; a line: the tick, then x,y,z of every second joint of the wrist's, then of the ankle's; every 7th tick
import os, sys
H = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(H, '../../../../..'); sys.path.insert(0, os.path.join(H, '..'))
import scene; from scene import C, sets
WAY = ((20, 0, 0), (50, 1.6, 0), (30, 0, 0), (40, 0, 1.1), (50, 0, -1.5), (30, -3.2, 0), (90, 0, 0)); OFF = ((-3, .9, 4.2), (.5, -.8, .6))
def run():
    foot = [100.0, 80.0]; at = lambda: [(foot[0] + x, foot[1] + y, z) for x, y, z in OFF]
    ch = [sets.lay(a, 176, 8, 1, C.LINKS[q]) for a, q in zip(at(), ('wrist', 'ankle'))]; out = []; t = 0
    for n, dx, dy in WAY:
        for _ in range(n):
            foot[0] += dx; foot[1] += dy; t += 1; hop = 3 if dx < -3 and t % 6 < 3 else 0      # his hand jumps as he falls
            for c, (x, y, z) in zip(ch, at()): c.tick((x, y, z + hop))
            C.apart(*ch)
            if t % 7 == 0: out.append(f'{t} ' + ' '.join(','.join(f'{v:.3f}' for v in p) for c in ch for p in c.p[::2]))
    return out
if __name__ == '__main__':
    to = os.path.join(ROOT, 'src/game/system/form/zombie/Chains/test_drag.txt'); os.makedirs(os.path.dirname(to), exist_ok=True); out = run(); open(to, 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines')
