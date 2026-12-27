# unseen.py: the chameleon by rule, from the sheets alone (assets/alien/mantis_<l>.png .txt), no picture of its own. line(F, ..) is what the game does; with test it is held against mantis.py's own paint
#   F     every px of layer body (and bodyb) of the frame, never uwing, wing or smear; holes in it of less than 22 px (counted by 4 neighbours) are filled
#   edge  px of F with a 4 neighbour outside F. lit(x, y) = sum of (.6 a + b) over a, b in -2..2 where (x+a, y+b) is outside F; x runs the way he faces. lit > 0: below or ahead, ink; else white
#   still 0 while he moves, else (quiet - 4) / 14 held in 0..1; quiet: frames of 2 ticks since he stood. under .5 the line is two px: ink also one px to the left, white with y one px inward (both axes)
#   glint a band |x / 2 + y + 34 - run| < 3, run = t * 1.3 mod 90 - 20: there the second px is white, at all times. t: frames of 2 ticks
#   shiver while he walks (quiet < 3): a row y with sin(y / 2 - .9 t) > .9 stands one px to the right
#   eyes  the o px of the frame within 5 px across and 4 up and down of mark eye: o; W where no eye px lies above it and one lies to the right; s where one lies above and one below; ink k round them (4 neighbours).
#         they lie over the line. from behind there is no mark and no eye
#   veil  0..1, 1/9 a frame. rank(px) > veil: the px is still drawn as in the picture, and the line is not drawn on it; a drawn px beside a gone one is s, W, e by level
#         rank: r = y div 4, k = (x + 2 (r mod 2)) div 5, X = 5k + 2, Y = 4r + 2, e = .16 (noise2(k, r, 4) - .5); a px of a blade .62 + .34 (1 - min(1, d / far)) + e, d from (X, Y) to the nearer tip mark,
#         far 23 34 52; the rest .05 + .56 (-Y / 26 held in 0..1) + e. of a blade: NEAR px from the line el0 tip0 or el1 tip1 (marks). eyes from veil .5 on
import sys, re, math, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 5)); S = ROOT + '/assets/alien'; T = ROOT + '/src/game/art/form/alien/test_unseen.txt'; sys.path[:0] = [ROOT + '/agent/workfiles/art/alien']; sys.path.append(ROOT + '/agent/workfiles/art/alien/game')
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def filled(P):
    X, Y = [q[0] for q in P], [q[1] for q in P]; free = {(x, y) for x in range(min(X) - 1, max(X) + 2) for y in range(min(Y) - 1, max(Y) + 2)} - set(P); F = set(P)
    while free:
        q = [free.pop()]; got = set(q)
        while q:
            x, y = q.pop()
            for a, b in N4:
                if (x + a, y + b) in free: free.discard((x + a, y + b)); got.add((x + a, y + b)); q.append((x + a, y + b))
        if len(got) < 22: F |= got
    return F
def eyes(P, eye):
    if not eye: return {}
    E = {q for q, c in P.items() if c == 'o' and abs(q[0] - eye[0]) <= 5 and abs(q[1] - eye[1]) <= 4}
    o = {(x, y): 'W' if (x, y - 1) not in E and (x + 1, y) in E else 's' if (x, y - 1) in E and (x, y + 1) in E else 'o' for x, y in E}
    return {**{(x + a, y + b): 'k' for x, y in E for a, b in N4}, **o}
def line(P, eye, t, quiet, lift=0):
    F = filled(P); still = min(1, max(0, quiet - 4) / 14); run = t * 1.3 % 90 - 20; ink, lit = {}, {}; out = {}
    for x, y in [q for q in F if any((q[0] + a, q[1] + b) not in F for a, b in N4)]:
        if sum(a * .6 + b for a in range(-2, 3) for b in range(-2, 3) if (x + a, y + b) not in F) > 0: ink[x, y] = 'k'; still < .5 and (x - 1, y) in F and ink.setdefault((x - 1, y), 'k')
        else:
            lit[x, y] = 'W'; g = abs(x * .5 + y + 34 - run) < 3
            if still < .5 or g: out.setdefault((x + ((x - 1, y) not in F), y + ((x, y - 1) not in F)), 'W' if g else 'y')
    out = {**out, **lit, **ink}      # ink wins, then white, then the second px
    if quiet < 3 and not lift: out = {(x + (math.sin(y * .5 - t * .9) > .9), y): c for (x, y), c in out.items()}
    return {**out, **eyes(P, eye)}
def seg(q, a, b): u, v = b[0] - a[0], b[1] - a[1]; k = min(1, max(0, ((q[0] - a[0]) * u + (q[1] - a[1]) * v) / (u * u + v * v or 1))); return math.dist(q, (a[0] + u * k, a[1] + v * k))
def blade(q, mk): return min(seg(q, mk[f'el{i}'], mk[f'tip{i}']) for i in (0, 1)) <= NEAR
NEAR = 7
def rank(x, y, l, mk, arm):
    from mantis import noise2
    r = y // 4; k = (x + 2 * (r % 2)) // 5; X, Y = k * 5 + 2, r * 4 + 2; e = (noise2(k, r, 4) - .5) * .16; far = (23, 34, 52)[l - 1]
    return .62 + .34 * (1 - min(1, min(math.dist((X, Y), mk[t]) for t in ('tip0', 'tip1')) / far)) + e if arm else .56 * min(1, max(0, -Y / 26)) + .05 + e
def sheet(l):
    import numpy as np; from PIL import Image; import game
    im = np.array(Image.open(f'{S}/mantis_{l}.png').convert('RGBA')); name = {v: k for k, v in game.RGB.items()}; box = {}; R = {}
    for w in map(str.split, open(f'{S}/mantis_{l}.txt')):
        if w[0] == 'body': box[int(w[1])] = tuple(map(int, w[2:])); continue
        P = {}; i = w.index('at')
        for q in w[i + 1:]:
            n, k, x, y = re.match(r'(\w+):(\d+),(-?\d+),(-?\d+)', q).groups()
            if n.rstrip('b') != 'body'[:len(n.rstrip('b'))] or n[:4] != 'body': continue
            a, b, W, H = box[int(k)]; P.update({(u + int(x) - 104, v + int(y) - 124): name[tuple(int(e) for e in im[b + v, a + u, :3])] for v in range(H) for u in range(W) if im[b + v, a + u, 3]})
        R[w[0], w[1], int(w[2])] = P, {w[j]: tuple(int(v) for v in w[j + 1].split(',')) for j in range(5, i - 1) if ',' in w[j + 1]}
    return R
if __name__ == '__main__':
    import game, mantis_moves as m, mantis as M, stage; from game import FACINGS
    out = open(T, 'w'); tot = bad = 0; ratio = []
    for l in (1, 2, 3):
        R = sheet(l)
        for f in FACINGS:
            for name, fr, q in (('lurk', 0, 40), ('lurk', 7, 6), ('sneak', 3, 0), ('sneak', 9, 0), ('dash', 11, 0), ('strike', 3, 9), ('strike', 9, 0)):
                while (name, f, fr) not in R: fr -= 1
                P, mk = R[name, f, fr]; mk = {k: (x - 104, y - 124) for k, (x, y) in mk.items()}; t = 13 + fr * 5; got = line(P, mk.get('eye'), t, q); tot += 1
                class C: pass
                me = C(); me.c = C(); me.c.t = t; me.level = l; me.f = 1; me.veil = 1; me.quiet = q; me.lift = 0; me.edge = 'c'; me.tip = lambda i: (0, 0); me.trunk = lambda: set(P); me.arm_px = lambda: set(); key = l, name, f, fr
                keep = M.eyes; M.eyes = lambda me: {}; _, paint = M.unseen(me, {}); M.eyes = keep; px = {(x, y): (0, 0, 0) for x in range(208) for y in range(208)}; sc = C(); sc.w = sc.h = 208; paint(px, 104, 124, sc); inv = {v: k for k, v in stage.RGB.items()}
                kit = {(x - 104, y - 124): inv[c] for (x, y), c in px.items() if c in inv and c != (0, 0, 0)}; E = eyes(P, mk.get('eye')); a = {k: v for k, v in got.items() if k not in E}; b = {k: v for k, v in kit.items() if k not in E}; d = sum(a.get(k) != b.get(k) for k in {*a, *b}); bad += d; ratio.append((d, len(a), len(E), key))
                out.write(f'{l} {name} {f} {fr} t {t} quiet {q}: ' + ' '.join(f'{c}{x},{y}' for (x, y), c in sorted(got.items())) + '\n')
    print(tot, 'frames, px that differ from the kit', bad, 'of', sum(r[1] for r in ratio)); print(sorted(ratio, key=lambda r: -r[0])[:4]); print('eyes', sorted({(k[0], k[2], e) for _, _, e, k in ratio}))
    old = m.marks; miss = more = n = 0               # and the eyes against the kit's
    for l in (1, 2, 3):
        for f in ('right', 'down'):
            for name in ('idle', 'lurk', 'sneak', 'dash', 'hurt', 'light1'):
                K = []; m.marks = lambda me: (K.append(M.eyes(me)), old(me))[1]; m.chain.cache_clear(); fr = m.moves(name, f, l); w = 0; K = K[::2] if name == 'lurk' else K
                for k, E in zip(fr, K):
                    up = max(0, k.lift); g = eyes(k.L[''], k.marks.get('eye')); a = {q for q, c in g.items() if c != 'k'}; b = {q for q, c in E.items() if c != 'k'}
                    if name == 'dash': dy = k.marks['eye'][1] - (min(q[1] for q in E) + max(q[1] for q in E)) // 2; b = {(x, y + dy) for x, y in b}
                    n += len(b); miss += len(b - a); more += len(a - b); w += len(a ^ b)
                print(l, f, name, len(fr), 'frames, eye px off', w, end='; ')
    print('all eye px', n, 'missed', miss, 'too many', more)
