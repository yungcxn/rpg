# fire_moves.py: one tongue of fire for all of his that burns (door, candelabra), for game.py: tongue<h>: h px high, a round of 18 frames, its foot at 0, 0. red; the game may lay it in another ramp. it leans -.12;
# leaning l its row k (0 foot, 1 tip) is laid (l + .12) * k ** 1.5 * h px aside. over 15 px: the hot wicks of the candelabra
from game import *
from rot import RED
HIGH = (5, 7, 9, 11, 13, 15, 18, 21, 24); NAMES = tuple(f'tongue{h}' for h in HIGH); ONLY = {n: ('right',) for n in NAMES}; N = 18
def tongue(h, i, w, lean, seed=0):                   # tallow.flame, its three clocks set to whole turns of a round
    q = i / N * math.tau; px = {}; high = max(2, h * (1 + .14 * math.sin(3 * q + seed) + .08 * math.sin(7 * q + seed * 3))); gap = high * (.74 + .08 * math.sin(2 * q + seed)) if high > 6 and i % 9 < 5 else 99
    for j in range(math.ceil(high)):
        k = j / high; r = w * (math.sin(min(1, k * 2.6 + .35) * math.pi / 2) if k < .3 else (1 - (k - .3) / .7) ** .75); o = lean * k ** 1.5 * high + math.sin(2 * q + k * 4.5 + seed) * k * w * .55
        if gap < j < gap + 1.6: continue
        for x in range(math.floor(o - r), math.ceil(o + r) + 1):
            d = abs(x - o) / max(.4, r)
            if d <= 1.05: px[x, -j] = RED[0] if d < .55 and k < .5 and j > 0 else RED[1] if d < .8 and k < .8 else RED[2]
    return ink(px)
def wide(h): return 1.7 + h * .07 if h < 16 else 1.9 * (.5 + h / 14)
def moves(name, f, level): h = int(name[6:]); return [Frame({'': tongue(h, i, wide(h), -.12)}) for i in range(N)] if level == 1 else []
