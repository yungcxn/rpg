# glass.py: the rule for what the game's pen draws in the old screen's glass (telly.py pic, inside): numbers in, px out. the set's pictures (tube_moves.py) are open where its glass is, so this is laid first,
# a px too wide does no harm. glass(level, ox, oy, ux, uy, vx, vy, m, t): o the middle of the glass, u and v a px up and a px across it on the screen; m what it shows: snow, who, near, dark, white, line;
# t in frames of 2 ticks. wires: level 3, the three cables that hang out over it, sway: how fast the set goes, px a frame. python3 glass.py: scratch/zombie/tight/glasses.txt, cases to port against
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import telly as T
def shows(L, U, V, m, t):                            # a place on the glass, up and across from its middle -> letter, None: no glass here
    _, _, gh, gw = T.GLASS[L]
    if L == 1: return None if math.hypot(U, V) >= gh / 2 else 'k' if m != 'white' and abs(V - 2.6 + .7 * U + (U > 1.5) * 1.2) < .6 and U > -1.5 else T.pic(V, U + gh / 2, t, m, .8)
    if abs(U) > gh / 2 or abs(V) > gw / 2: return
    if L == 2: return T.pic(V, U + gh / 2, t, m, 1.0)
    class s: pass
    s.t, s.m = t, m; return T.Telly.inside(s, V, U + gh / 2)
def glass(L, ox, oy, ux, uy, vx, vy, m='who', t=0):
    det = vx * uy - ux * vy; _, _, gh, gw = T.GLASS[L]
    if abs(det) < .06: return {}
    X, Y = abs(ux) * gh / 2 + abs(vx) * gw / 2, abs(uy) * gh / 2 + abs(vy) * gw / 2; out = {}
    for x in range(math.floor(ox - X), math.ceil(ox + X) + 1):
        for y in range(math.floor(oy - Y), math.ceil(oy + Y) + 1):
            a, b = x - ox, y - oy; V, U = (a * uy - ux * b) / det, (vx * b - a * vy) / det; c = shows(L, U, V, m, t)
            if c: out[x, y] = c
    return out
def wires(ox, oy, ux, uy, vx, vy, t=0, sway=0.0):
    from telly import curve, ink
    out = {}; gu, gv = T.GLASS[3][:2]; h = T.LV[3]['box'][0]
    for i, (v, l) in enumerate(((-11, 9), (-7, 13), (12, 11))):
        u = h * -.08 - 2 * i - gu; x, y = ox + ux * u + vx * (v - gv), oy + uy * u + vy * (v - gv); sw = -sway * .8 + math.sin(t * .06 + i) * .8
        out.update(ink({(round(a), round(b)): 'w' if j % 5 else 'u' for j, (a, b) in enumerate(curve([(x, y), (x + sw * .3, y + l * .5), (x + sw, y + l)]))}))
    return out
if __name__ == '__main__':
    import random; r = random.Random(3); O = []
    for L in (1, 2, 3):
        for m in ('snow', 'who', 'near', 'dark', 'white', 'line'):
            for i in range(24):
                yaw = math.radians(r.uniform(-75, 75)); tip = math.radians(r.uniform(-40, 40)); N = [round(q, 2) for q in (r.uniform(-20, 20), r.uniform(-30, 0), math.sin(tip), -math.cos(tip), math.cos(yaw), -math.sin(yaw) * .6)]; t = r.randrange(400)
                O.append(f"glass {L} {m} {t} {' '.join(map(str, N))} : " + ' '.join(f'{x},{y},{c}' for (x, y), c in sorted(glass(L, *N, m=m, t=t).items())))
    open(os.path.join(T.ROOT, 'agent/scratch/zombie/tight/glasses.txt'), 'w').write('\n'.join(O) + '\n'); print(len(O), 'cases, most px', max(l.count(',') // 2 for l in O))
