# limb.py: the rule for his own far arm, off him (arm.py Arm): the pen's, so that it bends to where the foe is. numbers in, px out. a place is (x, y, up): px of the screen on the ground, y toward us, and
# px over it; what goes toward or from us is D as long on the screen. P: the joints, the torn shoulder end first, the wrist last. deg: where the hand points on the screen, y down. t: frames of 2 ticks.
#   lay(level, root, az, angles) -> P: held at its root; az on the ground, 0 right, 90 toward us; angles three (shoulder end, middle, wrist), degrees over the ground, 90 up
#   stand(level, wrist x y, az, t, step, tall) -> P: on its fingers in the grass, the rest behind it (az: from the shoulder to the hand); crouch() the angles
#   Fall(P): no hand holds it all: tick(level, root, hand, his, aside) one tick of the game; root, hand: a place it is pinned to, or None; his: he has the other end (else his own arm keeps its elbow up);
#     aside: px a tick it is pushed to the right of the screen, as it trails after him seen from the front or behind (ASIDE, to the side of his hand), so that he does not hide it
#   on_foe(level, big, k, way) -> (x, y, up) from the foe's feet, deg, side: where the hand shuts on it; k 0 foot, 1 belt, 2 throat, between: it climbs; way: from the foe to him, on the screen's ground;
#     he above or below it: from the belt on it hangs at the foe's side, where his own hand is, else it hides his face
#   pointed(P, wrist, az) -> deg, side; eased(deg, want) one tick
#   blend(old, P, k) -> P: k 0 to 1 over 2.3 frames, when it comes from another state (off a foe, out of the grass) into his hand or back
#   limb(level, P, deg, side, open, t, spark, his, stand=None or (step, way), alive) -> px round (0, 0) of its places; shade(P) -> flat px. spark: frames since the cold spark left (level 3), 0 to 14
# drawn over him, or under him where the wrist lies further up the screen than the root by more than 1.5 (num says it for his own moves)
# while he drags one it lies over that one, else what is dragged after him from the front hides it
# python3 limb.py: scratch/zombie/tight/limbs.txt, cases to port against
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import arm as A
from arm import SEGS, HAND, KINK, SPOT, TALL, disc, line, rung, lerp, EASE
D = .6; G = .36; AIR, TURF = .955, .611; SHORT = .7; ASIDE = .5          # a tick: what it falls faster, what it keeps of its way in the air and on the grass; no length folds shorter than that
def three(q, f): return A.l3(q, f)
def lay(L, root, az, ang):
    a = math.radians(az); ca, sa = math.cos(a), math.sin(a) * D; P = [tuple(root)]; n = len(SEGS[L])
    for i, l in enumerate(SEGS[L]): e = math.radians((ang[i] if len(ang) == n and n != 3 else three(ang, i / (n - 1))) + KINK[L] * (-1) ** i); h = math.cos(e) * l; x, y, u = P[-1]; P.append((x + h * ca, y + h * sa, max(1, u + math.sin(e) * l)))
    return P
def stand(L, x, y, az, t, step=0, tall=0):
    a = math.radians(az); ca, sa = math.cos(a), math.sin(a) * D; n = len(SEGS[L]); P = [(x, y, (3.4, 4.6, 6.6)[L - 1] + tall * (.5, .8, 1.1)[L - 1] + math.sin(t * .5) * .6 * step)]
    for i in range(n - 1, -1, -1): e = math.radians(three(TALL[tall], i / (n - 1)) + KINK[L] * (-1) ** i * .7); h = math.cos(e) * SEGS[L][i]; X, Y, u = P[-1]; P.append((X - h * ca, Y - h * sa, max(1, u - math.sin(e) * SEGS[L][i])))
    return P[::-1]
class Fall:
    def __init__(s, P): s.P = [tuple(p) for p in P]; s.was = s.P[:]
    def tick(s, L, root=None, hand=None, his=True, aside=0):
        q = []; n = len(SEGS[L])
        for a, o in zip(s.P, s.was): v = [(a[k] - o[k]) * AIR * (TURF if a[2] <= 1.2 and k < 2 else 1) for k in range(3)]; q.append([a[0] + v[0] + aside, a[1] + v[1], max(1, a[2] + v[2] - G)])
        s.was = s.P
        for _ in range(12):
            if root: q[0] = list(root)
            if hand: q[-1] = list(hand)
            for i, l in enumerate(SEGS[L]):
                a, b = q[i], q[i + 1]; w = (b[0] - a[0], (b[1] - a[1]) / D, b[2] - a[2]); d = math.hypot(*w) or .01; wa, wb = int(not (i == 0 and root)), int(not (i == n - 1 and hand)); want = min(l, max(l * SHORT, d))
                if wa + wb and d != want: e = (d - want) / d / (wa + wb); a[0] += w[0] * e * wa; a[1] += w[1] * D * e * wa; a[2] += w[2] * e * wa; b[0] -= w[0] * e * wb; b[1] -= w[1] * D * e * wb; b[2] -= w[2] * e * wb
            if L == 1 and hand and not his: q[1][2] = max(q[1][2], q[-1][2] + 6)
            for a in q[1:-1] if hand else q[1:]: a[2] = max(1, a[2])
        s.P = [tuple(a) for a in q]; return s.P
def long(L): return sum(SEGS[L])
def on_foe(L, big, k, way):
    S = SPOT[bool(big)]; i = min(1, int(k)); u, v, w = (lerp(p, q, k - i) for p, q in zip(S[i], S[i + 1])); e = (HAND[L] - 8) * (.45 if k < 1.6 else .7); hop = math.sin(k % 1 * math.pi) * 1.5; far = u + e + hop
    x, y = way[0], way[1] / D; d = math.hypot(x, y) or 1; x, y = x / d, y / d; t = min(1, k) * abs(y); x, y = lerp(x, -.95 if y < 0 else .95, t), lerp(y, y * .3, t); d = math.hypot(x, y); x, y = x / d, y / d; a = math.radians(w); deg = math.degrees(math.atan2(-y * D * math.cos(a) + math.sin(a), -x * math.cos(a))); return (x * far, y * D * far + 1, max(2, v + (e * .6 if k > 1.3 else 0))), deg, 1 if x <= 0 else -1
def wrap(d): return (d + 180) % 360 - 180
def pointed(P, wrist, az): a, b = P[-2], P[-1]; deg = math.degrees(math.atan2(b[1] - b[2] - a[1] + a[2], b[0] - a[0])) - wrist * (1 if math.cos(math.radians(az)) >= 0 else -1); return deg, 1 if math.cos(math.radians(deg)) >= -.05 else -1
def eased(deg, want): return deg + max(-21, min(21, wrap(want - deg) * .535))
def blend(old, P, k): k = EASE['both'](min(1, k)); return [tuple(lerp(u, v, k) for u, v in zip(a, b)) for a, b in zip(old, P)]
def shade(P): return {(round(lerp(a[0], b[0], i / 11)) + q, round(lerp(a[1], b[1], i / 11))): 'g' for a, b in zip(P, P[1:]) for i in range(12) if lerp(a[2], b[2], i / 11) < 13 for q in (-1, 0, 1)}
def limb(L, P, deg, side, open_, t, spark=99, his=False, stand=None, alive=0.0):
    Q = [(x, y - u) for x, y, u in P]; g = {}; n = len(SEGS[L])
    for i in range(n): A.bone(g, L, i, Q[i], Q[i + 1])
    a, b = Q[0], Q[1]; d = math.dist(a, b) or 1; ux, uy = (a[0] - b[0]) / d, (a[1] - b[1]) / d; r = 2.4 + .5 * L; stub = {}; line(stub, a, (a[0] + ux * r, a[1] + uy * r), 3.4 if L < 3 else 3.8, 'uuw' if L < 3 else 'wwn'); e = (a[0] + ux * (r + .6), a[1] + uy * (r + .6))      # its torn end: cloth and a bit of bone
    stub.update({(round(e[0] - uy * q), round(e[1] + ux * q)): v for q, v in ((-1.2, 'u'), (0, 'W'), (1, 'y' if L > 1 else 'e'))}); rung(g, stub)
    for i in range(1, n): A.knob(g, L, Q[i])
    if L == 3 and 0 <= spark < 7: k = spark / 7 * n; i = int(k); x, y = lerp(Q[i][0], Q[i + 1][0], k - i), lerp(Q[i][1], Q[i + 1][1], k - i); disc(g, (x, y), 2.2, 'WWy'); g.update({(round(x) + p, round(y) + q): 'W' for p, q in ((-3, -1), (3, 1), (1, -3), (-1, 3), (2, -2), (-2, 2))})      # it runs down it joint to joint, then from finger to finger
    tips = A.legs_(g, L, Q[-1], P[-1][1] + 1, n, t, *stand) if stand else A.hand(g, L, Q[-1], deg, open_, t, side, alive)
    if L == 3 and 7 <= spark < 14: A.arc(g, [(round(x), round(y)) for x, y in tips], t)
    if his: rung(g, {(round(Q[0][0]) + x, round(Q[0][1]) + y): v for (x, y), v in {(-1, 0): 'e', (0, 0): 'e', (-1, 1): 'p', (0, 1): 'e'}.items()})
    return g
if __name__ == '__main__':
    import random; r = random.Random(4); O = []; most = 0; say = lambda P: ' '.join(f'{x:.3f},{y:.3f},{u:.3f}' for x, y, u in P); px_ = lambda g: ' '.join(f'{x},{y},{c}' for (x, y), c in sorted(g.items()))
    for L in (1, 2, 3):
        for i in range(60):
            az = r.randrange(0, 360, 5); ang = [r.randrange(-90, 170) for _ in range(3)]; root = (r.randrange(-8, 9), .5, r.randrange(2, 20)); P = lay(L, root, az, ang); deg, side = pointed(P, r.randrange(-14, 15), az); o = r.randrange(11) / 10; t = r.randrange(400); sp = r.randrange(16) if L == 3 else 99; g = limb(L, P, deg, side, o, t, sp, i % 2 == 0); most = max(most, len(g)); O.append(f"lay {L} {root[0]},{root[1]},{root[2]} {az} {ang[0]},{ang[1]},{ang[2]} : {say(P)}"); O.append(f"limb {L} {deg:.4f} {side} {o} {t} {sp} {int(i % 2 == 0)} : {say(P)} : {px_(g)}")
        for i in range(12): az = r.randrange(0, 360, 5); t = r.randrange(400); st = i % 3 / 2; P = stand(L, 0, 0, az, t, st, i % 2); O.append(f"stand {L} {az} {t} {st} {i % 2} : {say(P)} : {px_(limb(L, P, 0, 1, 1, t, 99, False, (st, 1 if math.cos(math.radians(az)) >= 0 else -1)))}")
        for i in range(12): k = r.randrange(0, 21) / 10; way = (r.randrange(-40, 41), r.randrange(-24, 25)); q, deg, side = on_foe(L, i % 2, k, way); O.append(f"on_foe {L} {i % 2} {k} {way[0]},{way[1]} : {say([q])} {deg:.3f} {side}")
        for his in (0, 1):
            f = Fall(lay(L, (0, 0, 12), 30, (30, 0, -30)))
            for i in range(40): hand = None if his and i < 20 else (20 + i * .3, 4, 6); root = (i * .5, 0, 9) if his else None; f.tick(L, root, hand, bool(his), .5 * (i > 30)); O.append(f"fall {L} {his} {i} : {say(f.P)}")
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/limbs.txt'), 'w').write('\n'.join(O) + '\n'); print(len(O), 'cases, most px', most)
