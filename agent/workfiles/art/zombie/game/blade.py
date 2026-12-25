# blade.py: the sword as the game's pen draws it, any level, any side, any length, on any frame: numbers in, px out. sword.py's steel and black (_sword, thorn) as picked, seen from
# the front and behind too. a frame gives where it goes through him: x y (px round his feet, y down), lean (degrees his trunk tips it), turn (degrees all of him is tipped over),
# high (px from there down to the grass), dug (1: what is under the turf is not seen). notch, stood: how far it is
# out of his back, a haul's reach, and 0..1 the whole of it when it stands in him as he lies; sheer: degrees the hilt gives. the game has: out (0 in him, 1 in to the guard, each step more a
# barb of his own black; it follows its goal by .45 a frame), hot (ticks since a blow), t (frames of 2 ticks)
import math
import sword as S
from sword import lerp, moved
ASIDE = dict(down=(-math.sin(math.radians(24)), .95 * math.cos(math.radians(24))), up=(-math.sin(math.radians(36)), -.95 * math.cos(math.radians(36))))      # a px ahead on the screen: it goes past him to his left, further from behind, or his head would hide it
def reach(level, out): n = lerp(S.NOSE[level], S.LEN[level] - S.SUNK[level], min(1, out)); return n, n + max(0, out - 1) * S.STEP[level]      # px of steel, px to the point
def tilt(level, out, lean, turn, high):              # degrees its point goes down: it levels as it comes out, never into the grass by itself
    a = lerp(S.AXIS, 5, min(1, out)) + lean
    if out > .5: a = min(a, math.degrees(math.asin(max(-1, min(1, (high - 2.5) / reach(level, out)[1])))))
    return a + turn
def view(facing, deg):                               # a px along it on the screen: its angle there, and how long it is seen
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    if facing == 'right': return deg, 1
    x, y = max(c, -.9 * s if facing == 'down' else -1) * ASIDE[facing][0], s + c * ASIDE[facing][1]; return math.degrees(math.atan2(y, x)), max(.3, math.hypot(x, y))
def blade(level, facing, x, y, lean, turn, high, dug=0, notch=0, stood=0, sheer=0, out=0, hot=0, t=0):
    """(px behind him, px before him, where its point is)"""
    deg = tilt(level, out, lean, turn, high); steel, tip = reach(level, out); back = lerp(S.SEAT[level], S.SUNK[level], min(1, out)) + notch * S.NOTCH[level] + stood * (S.LEN[level] - 2 * S.SUNK[level])
    a, k = view(facing, deg); r = math.radians(a); at = lambda d: (x + math.cos(r) * d * k, y + math.sin(r) * d * k); hilt, front = {}, {}
    if dug: tip = min(tip, max(0, (high + 1) / math.sin(math.radians(deg)))) if deg > 3 else tip; steel = min(steel, tip)
    a_, k_ = view(facing, deg + sheer); hilt = moved(S.sword(level, a_, 60, 0 if notch < .1 and stood < .1 else 1, t, u1=max(1, back - 1.5), fore=k_), *at(-back))
    if tip > 5.5 or out > .3:
        front = moved(S.sword(level, a, reach(level, out)[0], 0, t, u0=4.2 if facing == 'right' else 2, u1=steel, fore=k, hilt=False), *at(0)); more = tip - reach(level, out)[0]
        if more > 1: front.update(moved(S.thorn(level, round(a / 3) * 3, round(more * k), hot > 18, t // 3 % 18), *at(reach(level, out)[0] - 2 - (level == 3) * 2)))
    q = at(tip); return (front, hilt, q) if facing == 'up' or facing == 'down' and turn >= 50 else (hilt, front, q)      # from behind, and when he lies on his face, the hilt stands out of him toward the view
