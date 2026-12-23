# scene.py: the knife thrower's three clips -> idle, special, turned .png
from kit import *
M = cells(__file__)
W, H, TX, TY = 224, 104, 40, 80
def ease(a, b, t): t = max(0, min(1, t)); t = 1 - (1 - t) ** 2; return a + (b - a) * t
class Man:                                  # a throw: 8 frames of tell, a whip, a follow through that hangs
    def __init__(s): s.left = 5
    def frame(s, f, throws):
        for t in throws:
            if t - 9 <= f < t: return f'cocked{s.left}' if f < t - 3 else f'cocked_deep{s.left}'
            if f == t: s.left -= 1
            if t <= f < t + 2: return f'loose{s.left}'
            if t + 2 <= f < t + 6: return f'thrown{s.left}'
        return f'right{s.left}'
def planted(s, i, x, y, d=99):    # in the turf: its cut, its shadow, the knife; d: frames since it came, it quivers out
    s.flat(M[f'cast{i}'], x, y + 1); s.flat(M['turf'], x, y)
    s.put(M[f'stuck{i}' + ('a', 'b', 'a', 'b', '')[min(d // 2, 4)]], x, y, shadow=False)
def knife(s, f, t, i, x1, y1, n=5):   # leaves the open hand below his chin, bites, quivers, stays
    if f < t: return False
    if f < t + n:
        k = (f - t) / n; x0, y0 = TX + 26, TY - 9; far = f > t; x = x0 + (x1 - 10 - x0) * k; y = y0 + (y1 - 5 - y0) * k
        s.put(M['fly_long' if far else 'fly'], x, max(TY + 1, y1), lift=max(TY + 1, y1) - y, shadow=False); return False
    d = f - t - n; planted(s, i, x1, y1, d)
    if d < 6: s.put(M[f'clod{d // 2}'], x1, y1 + 1, shadow=False)
    return True
def idle():          # he closes the knives like a hand of cards and lets them spring open
    s = Scene(144, 64)
    def shut(k): return 0 if k < 0 or k >= 22 else 1 if k < 3 or k == 21 else 2 if k < 6 or k == 20 else 3
    for f in range(84):
        s.frame(); s.put(player('idle', 'down', f // 21), 18, 52)
        s.put(M[f'idle_down{shut(f - 10)}'], 62, 52); s.put(M[f'idle_right{shut(f - 50)}'], 100, 52)
    s.save(__file__, 'idle')
RING = [(17, 146, 89), (33, 149, 69), (45, 165, 53), (57, 178, 70), (69, 175, 91)]
def special():
    s = Scene(W, H); man = Man(); T = [t for t, _, _ in RING]; P, PY, SIX = 162, 83, 118; tree = (203, 78)
    for f in range(182):
        s.frame(); s.put(prop('tree'), *tree)
        for i, (t, x, y) in enumerate(RING): knife(s, f, t, i, x, y)
        # the man
        tx = TX
        if f < 78: c = man.frame(f, T)
        elif f < 88: c = 'empty'
        elif f < 98: c = 'drawn'
        elif f < SIX: c = 'wound0' if f < 102 or f % 4 < 2 and f > 110 else 'wound1'
        elif f < 140: c = 'loosed' if f < SIX + 2 else 'heaved'; tx = TX + (4 if f > SIX else 2)
        elif f < 152: c = 'kneel1' if f < 146 else 'kneel0'
        elif f < 158: c = 'hurt'; tx = round(ease(TX, TX - 9, (f - 152) / 5))
        else: c = 'kneel1' if f > 164 else 'kneel0'; tx = TX - 9
        s.put(M[c], tx, TY, shadow=f < 163)
        # the sixth
        if SIX <= f < SIX + 6:
            x = TX + 34 + (tree[0] - 18 - TX - 34) * (f - SIX) / 6; s.put(M['fly_long' if f > SIX else 'fly'], x, 84, lift=15, shadow=False)
        elif f >= SIX + 6:
            d = f - SIX - 6; s.put(M[('tree1', 'tree2', 'tree1', 'tree2', 'tree1', 'tree0')[min(d // 2, 5)]], tree[0] - 4, 84, lift=17, shadow=False)
        # the player
        if f < 22: s.put(player('walk', 'left', f // 3), P + 22 - f, PY)
        elif f < 26: s.put(player('idle', 'left', 0), P + 2, PY)
        elif f < SIX: s.put(player('idle', 'left', f // 16), P, PY)
        elif f < SIX + 16:
            k = f - SIX; s.put(player('roll', 'left', min(8, k * 9 // 16)), ease(P, P - 46, k / 15), PY)
        elif f < 146: s.put(player('run', 'left', (f - SIX - 16) // 2), P - 46 - (f - SIX - 16) * 4.4, PY)
        else:
            k = f - 146; X = P - 46 - 12 * 4.4
            if k < 14:
                i = 0 if k < 5 else 1 if k < 7 else 2 if k < 10 else 3; s.put(player('swing', 'left', i), X, PY)
                if 5 <= k < 10: s.put(slash('left', 1 + (k - 5) // 2), X, PY, z=1, shadow=False)
            else: s.put(player('idle', 'left', f // 16), X, PY)
        blood(s, f, 151, TX - 19, TY - 11, TY + 2, -1, 7, 4, .5); pool(s, f, 160, TX - 11, TY + 2, 13, 18)
    s.save(__file__, 'special')
def fallen(c):       # the legs folded away, the head sunk, the tail limp on the ground
    out = {}
    for (x, y), v in c.px.items():
        if v == 'k': continue
        if x > 6: q = (x, min(0, -9 - (y + 9) // 2 + 4)) if y < -6 else None
        elif y < -4: q = (x, y + 4 + (2 if x < -5 else 0))
        else: continue
        if q and q[1] <= 0: out[q] = v
    return Cell(ink(out))
def turned():
    s = Scene(W, H); man = Man(); man.left = 3; P, PY = 132, 83; HIT = 33; BACK_T = 104; END = 109
    dog, deadman = mob, None
    for f in range(152):
        s.frame()
        for i, x, y in ((0, 114, 90), (3, 118, 69)): planted(s, i, x, y)
        # the man: throws at the player, over him; his next throw comes too late
        if f < 60: c = man.frame(f, (HIT - 5,))
        elif f < 92: c = f'right{man.left}' if f % 24 < 12 else f'low{man.left}'
        elif f < END: c = 'cocked2'
        elif f < END + 9: c = 'hurt_knife'
        elif f < END + 14: c = 'sag'
        else: c = 'dead'
        tx = TX - (ease(0, 7, (f - END) / 5) if f >= END else 0); s.put(M[c], tx, TY, shadow=f < END + 15)
        if f >= END:
            for i, (dx, dy) in enumerate(((15, 4), (36, 1))):
                k = min(1, (f - END) / 7); s.put(M[f'lie{i}'], TX + 10 + (dx - 10) * k, TY + dy, lift=round(12 * (1 - k * k)), shadow=False)
        blood(s, f, END, TX - 17, TY - 11, TY + 2, -1, 6, 9, .6); pool(s, f, END + 15, TX - 6, TY + 1, 14, 20)
        # the dog comes at the player's back and meets the knife that was not for it
        if f < 22: s.put(mob('collie', f // 2, True), 224 - f * 2.6, 84)
        elif f < HIT: k = (f - 22) / (HIT - 22); s.put(mob('collie', 1, True), 166 - 16 * k, 84, lift=22 * k ** .7)
        elif f < HIT + 3: s.put(mob('collie', 1, True), 151, 84, lift=22)
        elif f < HIT + 9: k = (f - HIT - 3) / 6; s.put(mob('collie', 1, True), 151 + 13 * k, 84, lift=22 * (1 - k * k))
        else: s.put(fallen(mob('collie', 1, True)), 164, 85)
        if HIT <= f < 70: k = max(0, min(1, (f - HIT - 3) / 6)); s.put(M['stuck0' if k == 1 else 'tree0'], 148 + 13 * k, 86, lift=8 + 23 * (1 - k * k), shadow=False)
        pool(s, f, HIT + 11, 160, 87, 12); blood(s, f, HIT, 154, 58, 87, 1, 6, 2)
        if HIT - 5 <= f < HIT: k = (f - HIT + 5) / 5; s.put(M['fly_long' if k else 'fly'], TX + 26 + (142 - TX - 26) * k, 80, lift=80 - (TY - 9 - 18 * k), shadow=False)
        # the player: stands, then goes for the knife and gives it back
        if f < 54: s.put(player('idle', 'left', f // 16), P, PY)
        elif f < 64: s.put(player('walk', 'right', (f - 54) // 2), P + (f - 54) * 1.6, PY)
        elif f < 76:
            s.put(player('lift', 'right', 0 if f < 70 else 1), P + 16, PY)
            if f >= 70: s.put(M['his_right'], P + 16, PY, shadow=False, z=1)
        elif f < 90: s.put(player('carry', 'left', 0), P + 16, PY); s.put(M['his_left'], P + 16, PY, shadow=False, z=1)
        elif f < BACK_T: s.put(player('swing', 'left', 0), P + 17 + (f > 93), PY); s.put(M['his_back'], P + 17 + (f > 93), PY, shadow=False, z=-1)
        elif f < BACK_T + 14: s.put(player('throw', 'left', 0 if f < BACK_T + 3 else 1), P + 14, PY)
        else: s.put(player('idle', 'left', f // 16), P + 14, PY)
        if BACK_T <= f < END: k = (f - BACK_T) / 5; s.put(M['fly_long' if k else 'fly'].flip(), P - 7 - (P - 7 - TX - 20) * k, PY + 1, lift=14, shadow=False)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
