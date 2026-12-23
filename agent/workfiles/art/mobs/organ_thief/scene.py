import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
from hitman.gore import *
M = cells(__file__)
def join(*parts):
    px = {}
    for c, dx, dy in parts:
        for (x, y), l in c.px.items(): px[x + dx, y + dy] = l
    return Cell(px)
def jar(kind='jar', full=None, dx=0, dy=0):
    return [(M[kind], dx, dy)] + ([(M[full], dx, dy - 2)] if full else [])
def front(full='beat1', sink=0):
    return join(*jar('jar', full, 5, -19 + sink), (M['down'], 0, 0), (M['head_d'], -1, -14 + sink))
def side(full='beat1', sink=0, body='right'):
    return join(*jar('jar', full, -9, -13 + sink), (M[body], 0, 0), (M['head'], 1, -16 + sink), (M['arm'], 7, -10 + sink))
AT = {'coil': ((-9, -11), (0, -12)), 'reach': ((-10, -12), (1, -13)), 'grab': ((-9, -10), (3, -10)), 'rush': ((-9, -9), (3, -7)),
      'run1': ((-7, -11), (2, -12)), 'run2': ((-7, -12), (2, -13)), 'arch': ((-6, -13), (2, -14)), 'slump': ((-5, -10), (5, -7)),
      'dig': ((-5, -12), (7, -7))}
TAKEN = {'rip': 'reach', 'show': 'coil', 'stow': 'coil', 'stow2': 'coil', 'dig_show': 'dig', 'dig_stow': 'dig', 'dig_stow2': 'dig'}
def pose(n, full=None, jar_=None, jar='jar', hx=0, hy=0, back=False):
    J = globals()['jar']; body = TAKEN.get(n, 'reach' if n == 'grab' else n); low = 4 if n[:3] == 'dig' else 0
    (jx, jy), (x, y) = AT['grab' if n == 'rip' else body if n in TAKEN else n]; stow = 'stow' in n
    parts = J('jar_open' if stow else 'jar_t' if n == 'rush' else jar, full, jx, jy) + [(M[body], 0, 0)]
    if n[-5:] == 'stow2': parts += [(M['arm_over'], low, -low // 4 + 1)]
    elif stow: parts += [(M['arm_over'], low, -low // 4), (M['bare_heart'], jx, jy - 10)]
    parts.append((M['head'].flip() if back else M['head'], x + hx, y + hy))
    if n == 'reach': parts.append((M['claw'], 11, -13))
    if n == 'grab': parts.append((M['fist'], 12, -11))
    if n == 'rip': parts.append((M['held'], 14, -11))
    if n[-4:] == 'show': parts += [(M['arm_held'], 3 + low * 3 // 2, -9 + low), (M['held'], 14 + low * 3 // 2, -13 + low)]
    if n == 'rush': parts.append((M['claw'], 10, -1))
    return join(*parts)
def out(t): return 1 - (1 - max(0, min(1, t))) ** 3
def inn(t): return max(0, min(1, t)) ** 2
def ease(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
def beat(f, big='beat1', small='beat2'): return big if f % 24 < 4 or 8 <= f % 24 < 13 else small
def slot(i): return 16 + 16 * i, 19
def bar(s, kinds, pop={}, shake=(9, 0)):
    for i, k in enumerate(kinds):
        x, y = slot(i); x += shake[1] if i == shake[0] else 0
        s.over(heart(k).flat('W') if pop.get(i) == 0 else heart(k), x, y - {0: 3, 1: 3, 2: 2, 3: 1}.get(pop.get(i), 0))
def fly(s, x0, y0, x1, y1, t, up, small=False):
    s.over(M['bare_heart'], mix(x0, x1, t), mix(y0, y1, t) - 4 * up * t * (1 - t))
def burst(s, x, y, k):                              # x, y the jar's middle on the picture; k frames after the blow
    if k < 3: s.put(M['shard1'], x, y + 40, lift=34 + k, shadow=False)
    elif k < 9: j = k - 3; s.put(M['shard2'], x, y + 40, lift=(37, 38, 36, 31, 25, 18)[j], shadow=False)
def idle():
    s = Scene(176, 88)
    for f in range(72):
        s.frame(); sink = 1 if f % 36 in range(14, 30) else 0
        s.put(player('idle', 'right', f // 18), 28, 66)
        s.put(front(beat(f), sink), 78, 66); s.put(side(beat(f + 5), 1 if (f + 12) % 36 in range(14, 30) else 0), 134, 66)
        t = f % 36
        if 16 <= t < 22: s.put(M['drip'], 146, 68, lift=16 - (t - 16) ** 2 * .7, shadow=False)
        elif 22 <= t < 34: s.flat(M['splat'], 146, 68)
    s.save(__file__, 'idle')
def special():
    s = Scene(224, 112); Y = 78; HIT = 38; RUN = 74; CUT = 124; END = 162
    def tx(f): return 90 + (f - RUN) * 1.55
    for f in range(196):
        s.frame(); k = f - HIT; c = f - CUT; e = f - END; X = tx(CUT)
        # his way, seen from the player: stands, coils, spreads the hand, rushes, tears it out, looks at it, puts it in the jar
        if f < 8: s.put(side(None, f // 5), 160, Y, flip=True)
        elif f < 14: s.put(pose('coil'), 160 + (f - 8) // 3, Y, flip=True)
        elif f < 33: s.put(pose('reach', hy=0 if f < 17 or f > 28 else 1), 162 + (f > 28), Y, flip=True)
        elif k < 0: t = (f - 32) / 5; s.put(pose('rush'), mix(158, 86, t), Y, flip=True, lift=(1, 3, 3, 2, 0)[f - 33])
        elif k < 10: s.put(pose('grab'), 77 + (k // 2 % 2 if k > 3 else 0), Y, flip=True, z=-1)
        elif k < 13: s.put(pose('rip'), 77 + 11 * out((k - 9) / 3), Y, flip=True, z=1)
        elif k < 22: s.put(pose('show', hy=int(16 <= k)), 90, Y, flip=True)
        elif k < 30: s.put(pose('stow') if k < 27 else pose('stow2', 'beat1'), 90, Y, flip=True)
        elif f < RUN - 2: s.put(pose('coil', beat(k - 30)), 90, Y, flip=True)
        elif f < RUN: s.put(pose('coil', 'beat1'), 90, Y)
        elif c < 0:
            i = (f - RUN) // 4; s.put(pose('run1' if i % 2 == 0 else 'run2', beat(f), back=RUN + 18 <= f < RUN + 32), tx(f), Y, lift=1 - i % 2)
        elif c < 14: a = pose('arch', jar='jar_broken'); s.put(a.flat('W') if c == 0 else a, X + 8 * out(c / 6), Y, lift=(0, 2, 3, 2, 1, 0)[min(c, 5)])
        elif e < 0: s.put(pose('slump', jar='jar_broken', hy=-2 if c < 16 else (c // 9) % 2), X + 8, Y)
        elif e < 5: a = pose('slump', jar='jar_broken'); s.put(a.flat('W') if e == 0 else a, X + 8 + 5 * out(e / 4), Y)
        elif e < 9: s.put(M['topple'], X + 14, Y, lift=(3, 4, 3, 1)[e - 5])
        else: s.put(M['dead'].flip(), X + 15, Y, shadow=e < 13)
        if 33 <= f < 43: s.put(M['dust1' if f < 37 else 'dust2'], 170 + (f - 33) // 2, Y + 1, lift=(f - 33) // 3, shadow=False, z=-4)
        # the player: struck, held by the hand in his chest, thrown back when it goes, then after him
        if k < 0: s.put(player('idle', 'right', f // 16), 60, Y)
        elif k < 2: s.put(player('flash', 'right'), 60, Y)
        elif k < 10: s.put(player('hurt', 'right'), 60 + (k // 2 % 2 if k > 3 else 0), Y)
        elif k < 28: s.put(player('hurt', 'right'), 60 - 9 * out((k - 9) / 6), Y)
        elif f < RUN + 2: s.put(player('idle', 'right', 0), 51, Y)
        elif f < CUT - 4: s.put(player('run', 'right', (f - RUN - 2) // 2), mix(51, 134, (f - RUN - 2) / (CUT - RUN - 6)), Y)
        elif c < 0: s.put(player('swing', 'right', 0), 134 + (f - CUT + 4), Y)
        elif c < 9: s.put(player('swing', 'right', min(3, 1 + c // 2)), 138 + 4 * out(c / 4), Y)
        elif e < -6: s.put(player('idle', 'right', f // 16), 142, Y)
        elif e < 0: s.put(player('swing', 'right', 0), 142, Y)
        elif e < 8: s.put(player('swing', 'right', min(3, 1 + e // 2)), 142 + 5 * out(e / 4), Y)
        else: s.put(player('idle', 'right', f // 16), 147, Y)
        if 0 <= c < 3: s.put(slash('right', c + 1), 140, Y, shadow=False, z=5)
        if 0 <= e < 3: s.put(slash('right', e + 1), 145, Y, shadow=False, z=5)
        blood(s, 55, Y, k, -1, 13, 2, 4); blood(s, 66, Y + 2, k - 10, 1, 13, 4, 5, z=-5); blood(s, X + 20, Y - 1, e, 1, 11, 0, 6)
        # the trail of your blood, the glass, the pool
        for i, x in enumerate((104, 122, 141, 158)):
            if tx(f) > x + 8 and f >= RUN: s.flat(M['trail' if i % 2 else 'trail2'], x, Y + (1, 3, 0, 2)[i])
        JX, JY = X - 4, Y - 30
        if c >= 0: burst(s, JX, JY + 9, c)
        if c >= 9: s.flat(M['glass'], JX - 2, Y + 3)
        puddle(s, X + 16, Y + 1, e - 9, 18)
        # one heart: it leaves the bar as it leaves the chest, and comes back out of the jar
        x2, y2 = slot(2)
        if k < 0: bar(s, ['full'] * 3)
        elif k < 10: bar(s, ['full', 'full', 'cracked'], shake=(2, (k // 2 % 2) * 2 - 1))
        elif c < 27: bar(s, ['full', 'full', 'empty'], {2: (k - 10) // 2})
        else: bar(s, ['full'] * 3, {2: (c - 27) // 2})
        if 1 <= c < 9: s.over(M['bare_heart'], JX - 1, JY + 6 - 16 * out(c / 7))
        elif 9 <= c < 27: fly(s, JX - 1, JY - 10, x2, y2, ease((c - 8) / 19), 4)
    s.save(__file__, 'special')
def turned():
    s = Scene(224, 112); Y = 76; DX = 128; IN = 30; AT_IT = 72; HIT = 128; END = 170; BX = 162
    for f in range(204):
        s.frame(); c = f - HIT; d = f - AT_IT; e = f - 6; h = f - END
        s.put(prop('tree'), 22, 90); s.put(prop('bush'), 92, 108, z=3)
        # the player's own kill
        puddle(s, BX - 4, Y + 7, e - 7, 14, 2.0); blood(s, BX + 5, Y + 3, e, 1, 8, 1, 5)
        if e < 0: s.put(mob('grazer', 0), 148, Y + 2)
        elif e < 5: g = mob('grazer', 1); s.put(g.flat('W') if e < 2 else g, 148 + 12 * out(e / 4), Y + 2, lift=(1, 3, 3, 2, 0)[e])
        else: s.put(M['beast_dead'], BX - 2, Y + 4)
        # he watches from behind the tree, comes, kneels, digs, takes, and sits with two in the jar
        if f < IN: s.put(side(beat(f), 0 if f < 12 else 1), 27 + 6 * out((f - 12) / 8), 86)
        elif d < 0: i = f // 4; t = (f - IN) / (AT_IT - IN); s.put(side(beat(f), i % 2, 'walk1' if i % 2 else 'right'), mix(33, DX, t), mix(86, Y, ease(t)))
        elif d < 20: s.put(pose('dig', beat(f), hy=2 if d in range(4, 9) or d in range(12, 18) else 0), DX, Y)
        elif d < 30: s.put(pose('dig_show', beat(f), hy=-1), DX, Y)
        elif d < 38: s.put(pose('dig_stow', beat(f)) if d < 35 else pose('dig_stow2', 'two1'), DX, Y)
        elif c < 0: s.put(pose('dig', beat(f, 'two1', 'two2')), DX, Y)
        elif c < 14: a = pose('arch', jar='jar_broken'); s.put(a.flat('W') if c == 0 else a, DX + 5 * out(c / 6), Y, lift=(0, 2, 3, 2, 1, 0)[min(c, 5)])
        elif h < 0: s.put(pose('slump', jar='jar_broken', hy=-2 if c < 16 else (c // 9) % 2), DX + 5, Y)
        elif h < 5: a = pose('slump', jar='jar_broken'); s.put(a.flat('W') if h == 0 else a, DX + 5 + 4 * out(h / 4), Y)
        elif h < 9: s.put(M['topple'], DX + 9, Y + 6, lift=(5, 5, 4, 2)[h - 5], z=3)
        else: s.put(M['dead'].flip(), DX + 10, Y + 7, shadow=h < 13, z=3)
        blood(s, DX + 22, Y + 6, d - 20, 1, 10, 4, 5, z=-5)
        # the player kills, goes behind the bush, waits, comes up behind him, breaks the jar, ends it
        g = d - 26
        if e < 0: s.put(player('swing', 'right', 0), 122, Y)
        elif e < 9: s.put(player('swing', 'right', min(3, 1 + e // 2)), 122 + 4 * out(e / 4), Y)
        elif f < 20: s.put(player('idle', 'right', 0), 126, Y)
        elif f < 32: t = (f - 20) / 12; s.put(player('run', 'left', f // 2), mix(126, 92, t), mix(Y, 102, ease(t)))
        elif g < 0: s.put(player('idle', 'right', f // 16), 92, 102)
        elif g < 20: t = g / 20; s.put(player('walk', 'up' if t < .7 else 'right', f // 3), mix(92, 100, max(0, t * 2 - 1)), mix(102, Y, min(1, t * 1.4)))
        elif c < -8: s.put(player('idle', 'right', 0), 100, Y)
        elif c < 0: s.put(player('swing', 'right', 0), 100, Y)
        elif c < 9: s.put(player('swing', 'right', min(3, 1 + c // 2)), 100 + 6 * out(c / 4), Y)
        elif h < -7: s.put(player('idle', 'right', f // 16), 106, Y)
        elif h < 0: s.put(player('swing', 'right', 0), 106, Y)
        elif h < 8: s.put(player('swing', 'right', min(3, 1 + h // 2)), 106 + 5 * out(h / 4), Y)
        else: s.put(player('idle', 'right', f // 16), 111, Y)
        if 0 <= e < 3: s.put(slash('right', e + 1), 126, Y, shadow=False, z=5)
        if 0 <= c < 3: s.put(slash('right', c + 1), 104, Y, shadow=False, z=5)
        if 0 <= h < 3: s.put(slash('right', h + 1), 109, Y, shadow=False, z=5)
        blood(s, DX + 18, Y + 6, h, 1, 12, 0, 5, z=-4); puddle(s, DX + 8, Y + 8, h - 9, 18)
        JX, JY = DX - 5, Y - 28
        if c >= 0: burst(s, JX, JY + 9, c)
        if c >= 9: s.flat(M['glass'], JX - 2, Y + 3)
        a, b = c - 27, c - 33
        bar(s, ['full', 'full' if b >= 0 else 'empty', 'full' if a >= 0 else 'empty'], {1: b // 2 if b >= 0 else 9, 2: a // 2 if a >= 0 else 9})
        for i, late in ((1, 0), (2, 6)):
            q = c - late; X = JX - 6 + 11 * (i - 1); x2, y2 = slot(3 - i)
            if 1 <= c < 9 + late: s.over(M['bare_heart'], X, JY + 6 - (16 + 3 * i) * out(c / 7))
            elif c >= 9 and q < 27: fly(s, X, JY - 10 - 3 * i, x2, y2, ease((q - 8) / 19), 4)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ['idle', 'special', 'turned']: globals()[n]()
