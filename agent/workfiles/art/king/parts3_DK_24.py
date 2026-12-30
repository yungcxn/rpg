# parts3_DK_24.py: what DK_24, DK_25, DK_27, DK_28 share: a coat out of a grid whose sleeves swing, an arm in profile, crowns on the brow, small falling things
from parts3_DK_6 import *
from parts_g import turned
from parts2_q import him_in
STEP = (3, 1, -2, -3, -1, 2)
def suit(text, x0, y0, fr, t, arm=3):                 # a front or back coat; its outer columns are the sleeves, they swing against each other
    g = text.split(); w = max(map(len, g)); a = 0 if fr.act == 'idle' else (1, 1, 0, -1, -1, 0)[t % 6]; o, s = {}, {}
    for (x, y), c in rows(x0, y0, text).items():
        k = x - x0
        if k < arm: s[x, y + (a if y > y0 + 1 else 0)] = c
        elif k >= w - arm: s[x, y - (a if y > y0 + 1 else 0)] = c
        else: o[x, y] = c
    return move(over(s, o), 0, fr.bob)
def sidearm(fr, t, tones, hand='ou', top=-9, x=-1, low=-4):   # tones light body dark: the near arm over the middle of the trunk
    dx = 0 if fr.act == 'idle' else STEP[t % 6]; o = {}
    for y in range(top, low + 1):
        v = (y - top) / (low - top); m = x + round(dx * v)
        for i in range(3): o[m + i, y] = tones[i]
        if y == low: o[m, y] = tones[0]; o[m + 1, y] = hand[0]; o[m + 2, y] = hand[1]
    return move(ringed(o), 0, fr.bob)
def atop(text, fr, t, low=-16, start=2, on='sou', to='W', dx=0, dy=0, tl=0.):   # a crown on the brow, inked, its glint once a loop
    g = text.split(); w = max(map(len, g)); px = tilt(grid(text, -(w // 2), low), tl) if tl else grid(text, -(w // 2), low)
    return move(ringed(glint(px, t, start, 1.3, 2, on, to)), dx - (fr.dir == 'right'), fr.bob + dy)
def fall(t, born, life, x, y, vx, floor, pics, rest=6):       # one thing that falls from x, y with a curve, lies on the ground and is gone: pics falling.., lying
    a = (t - born) % N
    if a >= life + rest: return {}
    k = min(1, a / life); p = pics[-1] if a >= life else pics[min(len(pics) - 2, int(k * (len(pics) - 1)))]
    return rows(round(x + vx * min(a, life)), round(y + (floor - y) * k * k), p)
def drifted(px, fr, a):                               # what lies on the grass stays there while he goes on
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); return move(px, -round(vx * a), -round(vy * a))
