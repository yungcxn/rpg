# scene.py: the beekeeper's three clips -> idle, special, turned .png
from figure import *
M = cells(__file__); W, H = 224, 112
def ease(a, b, t): t = max(0, min(1, t)); t = 1 - (1 - t) ** 2; return a + (b - a) * t
class Bees:                                  # a body with weight that goes where she is, its tail on its own path
    def __init__(s, x, y): s.x, s.y, s.vx, s.vy, s.way = x, y, 0, 0, [(x, y)] * 40
    def go(s, tx, ty, speed, turn=.16):
        d = math.dist((s.x, s.y), (tx, ty)) or 1; v = min(speed, d * .25)
        s.vx += ((tx - s.x) / d * v - s.vx) * turn; s.vy += ((ty - s.y) / d * v - s.vy) * turn
        s.x += s.vx; s.y += s.vy; s.way = [(s.x, s.y)] + s.way[:39]
    def draw(s, sc, f, z=0):           # in flight no body, only bees: thick at the front, strung out behind; at rest they pack round a core
        q = s.way; k = min(1, math.dist(q[0], q[9]) / 20); ground = s.y + 14; put = lambda c, x, y, flip, z: sc.put(c, x, ground, lift=ground - y, flip=flip, shadow=False, z=z)
        if k < .75:
            r = 7.5 * (1 - k * .8); core = swarm([(s.x, s.y - sc.h), (s.x - s.vx, s.y - s.vy - sc.h)], [r, r * .8], f // 2, 3, 2, tight=True)
            sc.put(Cell({(x, y + sc.h - round(ground)): c for (x, y), c in core.items()}), 0, ground, shadow=False, z=z)
        for i in range(48):
            n = noise(i, 1); lag = n * n * 15 * k; j = int(lag); (x0, y0), (x1, y1) = q[j], q[j + 1]; x, y = x0 + (x1 - x0) * (lag - j), y0 + (y1 - y0) * (lag - j)
            wide = (7 + 4 * k) * (1 - .45 * n) * (.35 + .75 * noise(i, 2)); way = 1 if i % 2 else -1; a = i * 2.4 + way * f * (.16 + .14 * noise(i, 3)); d = wide * (1 + .3 * math.sin(f * .21 + i))
            put(M[f'stray{(f + i) // 2 % 2}'] if i % 3 == 0 else BEE[i % 2], x + 1.35 * d * math.cos(a), y + .85 * d * math.sin(a), (math.sin(a) * way > 0) if k < .5 else s.vx < 0, z)
BEE = [Cell(ink({(0, -1): 's', (1, -1): 'k', (2, -1): 's', (0, 0): 'o', (1, 0): 'k', (2, 0): 'o'})), Cell(ink({(0, -2): 's', (1, -2): 's', (0, -1): 'k', (1, -1): 'k', (0, 0): 'o', (1, 0): 'o'}))]
def queen(s, x, y, z, f, dx=-1, long=12, wave=2):   # she and her ribbon, the ribbon trailing toward dx
    n = {(a, b - z): c for (a, b), c in ribbon(x, y - 2, x + dx * long, y - 5, f / 2, wave).items()}
    s.put(Cell(ink(n)), 0, z, shadow=False); s.put(M[f'cage{f // 2 % 2}'], x, z, lift=z - y + 1, shadow=False)
def heap(s, x, y, f, k):          # they have her: a mat that spreads and creeps over the ground, a hump that wanders in it, a tongue that lifts and sinks
    e = ease(0, 1, k / 26); a, b = -5 - 6 * e + 1.6 * math.sin(f * .13), 5 + 7 * e + 1.6 * math.sin(f * .11 + 2); h = 5 * math.sin(k * .1 + .6); up = max(0, math.sin(k * .17 - 1.2)) * 6; o = max(0, math.sin(k * .15 + 1.6)) * 5
    s.put(Cell(swarm([(h, -6), (h, -4)], [5.5, 5], f // 2, 2.4, 3, more=(([(a, -1), (0, -3), (b, -1)], [2.4, 4.4, 2.4]), ([(h, -7), (h + up * .3, -7 - up)], [4.4, 3.6]), ([(-h, -3), (-h * 1.3, -4 - o)], [4, 3])), tight=True)), x, y)
    for i in range(3):
        q = (f + i * 13) % 39 / 39; s.put(M[f'stray{(f + i) // 2 % 2}'], x + (a, h, b)[i] + (-9, 5, 9)[i] * math.sin(math.pi * q), y + 1, lift=4 + (12, 20, 14)[i] * math.sin(math.pi * q), flip=q > .5, shadow=False)
def bar(s, x, y, f, t):           # his hearts, a half of the last one goes at t
    if t <= f < t + 34:
        for i in range(3):
            for kind in ('empty', 'half' if i == 2 else 'full'): s.over(heart(kind).flat('W') if i == 2 and f < t + 3 else heart(kind), x - 11 + 11 * i, y + (f - t < 6 and (f + i) % 2))
def idle():
    s = Scene(144, 64)
    for f in range(80):
        s.frame(); t = f // 5 % 4; s.put(player('idle', 'down', f // 20), 18, 54)
        s.put(M[f'down{t}'], 58, 54); s.put(M[f'right{t}'], 104, 54)
    s.save(__file__, 'idle')
def special():
    s = Scene(W, H); KX, KY = 42, 84; THROW, HOOK, GO, POINT, STING, ROLL, END = 28, 36, 48, 62, 98, 107, 172; b = None
    px, py, kx, ky = 132, 86, KX, KY
    for f in range(END):
        s.frame(); k = f - THROW
        # him: throws her, takes up the crook, walks after his bees and points them on; bare, he goes for her
        if f < 12: c = f'right{f // 5 % 4}'
        elif f < THROW: c = 'windup' if f < 15 else f'wind{f // 4 % 4}' if f < 20 else f'windback{f // 3 % 2}'
        elif f < 56: c = 'flung'; kx = KX + min(4, k * 2)
        elif f < POINT: c = 'point0'
        elif f < STING: j = f - POINT; c = ('pointup' if f > 76 else 'point') + str(j // 4 % 4 if j > 5 else 1); kx += .75 * (j > 5)
        elif f < ROLL + 8: c = 'pointup0'
        elif f < 126: c = f'bare{f // 9 % 2}'
        elif f < 154: c = f'walk{(f - 126) // 5 % 4}'; kx += .8; ky -= .25
        else: c = f'bare{f // 9 % 2}'
        s.put(M[c], kx, ky)
        # the player: hooked, runs three ways, is stung, rolls her off
        run = f - GO - 4
        if f < HOOK: act = player('idle', 'left', f // 14)
        elif f < HOOK + 4: act, px = player('hurt', 'left', 0), 132 + (f - HOOK) * 1.5
        elif run < 0: act = player('idle', 'left', f // 5)
        elif f < STING:
            if run < 22: px += 2.8; act = player('run', 'right', run // 2)
            elif run < 38: py -= 2.2; act = player('run', 'up', run // 2)
            else: px -= 2.8; act = player('run', 'left', run // 2)
        elif f < ROLL: px -= max(0, 2.2 - (f - STING) * .5); act = player('flash' if f < STING + 2 else 'hurt', 'left', 0)
        elif f < ROLL + 18: px -= 3.2 * (1 - (f - ROLL) / 30); act = player('roll', 'left', (f - ROLL) // 2)
        elif f < ROLL + 26: act = player('idle', 'left', 0)
        else: act = player('idle', 'right', f // 14)
        s.put(act, px, py)
        bar(s, px, py - 28, f, STING); blood(s, f, STING, px + 2, py - 13, py + 3, 1, 4, 6, .7) if f < STING + 1 else None
        # she
        if f < THROW: pass
        elif f < HOOK:
            j = (k + 1) / 8; qx = KX + 26 + (px + 2 - KX - 26) * j; qy = KY - 20 + 10 * j - 14 * math.sin(math.pi * j); queen(s, qx, qy, 90, f, -1, 14)
        elif f < ROLL:
            side = -1 if 0 <= run < 22 else 1 if run >= 38 else 0; qx, qy = px + (side * 6 if run >= 0 else -5), py - 8
            queen(s, qx, qy, py + 1, f, side or -1, 15 if run >= 0 else 11, 2 if run >= 0 else 1); lie = (px, py)
        else:
            j = min(1, (f - ROLL) / 6); qx, qy = lie[0] + 5 + 4 * j, lie[1] - 3 - 6 * (1 - j * j)
            if f < ROLL + 22: queen(s, qx, qy, lie[1], f, 1, 13, 1)
        # the bees: on his chest, torn off, held a beat over him, then after her
        if f >= THROW:
            if not b: b = Bees(KX + 15, KY - 10)
            if f < HOOK: b.go(KX + 26, KY - 20, 3.2, .4)
            elif f < GO: b.go(KX + 30, KY - 24 + 2 * math.sin(f), 1, .3)
            else: b.go(qx, qy - 3, 2.6 if f < GO + 6 else 3.1 if f < ROLL else 3.6, .22)
            if f < ROLL + 16: b.draw(s, f)
            else: s.put(Cell(ink(ribbon(9, -2, 24, -3, 1, 1))), qx, lie[1] + 2, shadow=False); heap(s, qx, lie[1] + 2, f, f - ROLL - 16)
    s.save(__file__, 'special')
def turned():
    s = Scene(W, H); KX, KY = 52, 82; PX, PY = 128, 84; LIFT, THROW, HOOK, STING, KNEEL, FALL, END = 16, 40, 46, 78, 112, 128, 166; b = Bees(204, 46)
    for f in range(END):
        s.frame(); k = f - HOOK
        # the player finds her in the grass, lifts her, gives her back
        px = PX
        if f < 8: s.put(player('walk', 'left', f // 2), PX + 8 - f, PY)
        elif f < LIFT: s.put(player('lift', 'left', 0), PX, PY)
        elif f < LIFT + 4: s.put(player('lift', 'left', 1), PX, PY)
        elif f < THROW - 6: s.put(player('carry', 'left', 0), PX, PY)
        elif f < THROW: s.put(player('carry', 'left', 1), PX + 2, PY)
        elif f < THROW + 10: s.put(player('throw', 'left', 0 if f < THROW + 2 else 1), PX - 3, PY)
        elif 84 <= f < 100: s.put(player('walk', 'left', (100 - f) // 3), PX - 3 + (f - 84) * .7, PY)
        else: s.put(player('idle', 'left', f // 16), PX - 3 + (11 if f >= 100 else 0), PY)
        # him: comes for her, is hit, loses the hive, his own bees find the bare face
        x = KX - (ease(0, 9, k / 8) if k >= 0 else 0) + (f * .5 - HOOK * .5 if k < 0 else 0)
        if k < 0: c = f'walk{f // 5 % 4}'
        elif k < 16: c = 'struck'
        elif f < STING: c = 'stand'
        elif f < KNEEL: c = f'claw{f // 3 % 4}'; x += round(2 * math.sin(f * .7))
        elif f < FALL: c = f'kneel{f // 4 % 4}'
        elif f < FALL + 4: c = 'topple'
        else: c = 'fallen'
        s.put(M[c], x, KY)
        if k >= 0: j = min(1, k / 8); s.put(M['dropped'], KX + 22 + 8 * j, KY + 4 - (0 if j == 1 else 1), lift=12 * (1 - j * j), shadow=j < 1)
        # the hive: up, over, down on its side, a last roll
        if k >= 0:
            j = min(1, k / 13); s.put(M['hive' if k < 5 else 'hive_on_side'], KX - 8 - 22 * j - (min(4, (k - 13) / 2) if k > 13 else 0), KY - 6, lift=max(0, 16 + 34 * j - 50 * j * j) if k < 13 else 0)
        # she: in the grass, on his hands, through the air, round his neck
        if f < LIFT: qx, qy, z = PX - 9, PY + 3, PY + 3; queen(s, qx, qy, z, 0, -1, 10, 1)
        elif f < THROW: qx, qy, z = PX + (1 if f < THROW - 6 else 5), PY - 24, PY + 1; queen(s, qx, qy, z, f, 1, 13, 1)
        elif f < HOOK: j = (f - THROW + 1) / 6; qx, qy, z = PX - 10 - (PX - 10 - KX - 6) * j, PY - 20 + 3 * j - 6 * math.sin(math.pi * j), PY + 2; queen(s, qx, qy, z, f, 1, 15)
        else:
            low = 0 if f < KNEEL else 3 if f < FALL else 8; qx, qy, z = x + (0 if f >= STING else -1), KY - 7 + low, KY + 1
            if f < STING: queen(s, qx, qy, z, f, 1, 11, 1)
        # the bees: after her, wherever she is
        if f < THROW: b.go(196 - f * .5, 52 + 4 * math.sin(f * .3), 2.2)
        elif f < HOOK + 6: b.go(186, 44, 1.2)
        elif f < STING: b.go(x + 2, KY - 20, 6.2 if f < STING - 7 else 9, .35)
        if f < STING: b.draw(s, f, 60 if f > STING - 6 else 0)
        else:
            if f >= FALL + 4: w = 1.5 * math.sin(f * .16); s.put(Cell(swarm([(8 + w, -8), (3, -8 - w), (-4 - w, -7)], [6.5, 5, 2.6], f // 2, 2.2, 3, more=(([(12, -3), (17 + w, -1)], [3, 2]),))), x, KY + 1, shadow=False)
            for i in range(3): s.put(M[f'stray{(f + i) // 2 % 2}'], x + 19 * math.cos(f * .16 + i * 2.1), KY + 2, lift=(16 if f < FALL else 9) + 9 * math.sin(f * .23 + i * 2.1), shadow=False)
        for i, (at, way) in enumerate(((STING + 6, 1), (STING + 20, -1), (KNEEL - 4, 1))): blood(s, f, at, KX - 9 + 9 * way, KY - 14, KY + 3, way, 4, 3 + i, .5)
        pool(s, f, FALL + 6, KX - 1, KY + 2, 15, 26)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
