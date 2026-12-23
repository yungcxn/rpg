import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from night import *
from gore import *
M = cells(__file__); W, H = 224, 112; HAT, HAT2 = M['hat'], M['hat2']
def body(up, lo, bob=0): return over((M[lo], 0, 0), (M[up], 0, bob))
def walk(i): i %= 4; return body('up_walk', f'lo_{i + 1}', 1 - i % 2)
HOLD = [body('up_hold', f'lo_{c}') for c in 'abcb']
def out(t): return 1 - (1 - max(0, min(1, t))) ** 3      # fast, then settles
def inn(t): return max(0, min(1, t)) ** 2
def mix(a, b, t): return a + (b - a) * t
class Night(Scene):
    def __init__(s, w=W, h=H): super().__init__(w, h, night=True); s.lights = []
    def frame(s): super().frame(); s.lights = []
    def light(s, x, y, rx, ry, v=0):
        c = pool(x, y, rx, ry, v); s.lights.append(c.px); s.flat(c, 0, 0)
    def lit(s, x, y): return any((round(x), round(y) + d) in l for l in s.lights for d in (0, -1))
    def man(s, c, x, y, extra=(), flash=False, white=False, **k):
        c = c.flat('W') if white else c; c = flashed(c) if flash else day(c) if s.lit(x, y) or white else dark(c)
        s.put(join((c, 0, 0), *((M[n], dx, dy) for n, dx, dy in extra)), x, y, **k)
        s.now['fig'][-1][2].glow = True
    def fig(s, c, x, y, lift=0, flash=False, table=NIGHT, **k):
        if c is HAT or c is HAT2: table = DARK
        c = c if c.glow else day(c) if flash or s.lit(x, y) else dark(c, table)
        s.put(c, x, y, lift=lift, **k)
    def lie(s, c, x, y): s.flat(day(c) if s.lit(x, y) else dark(c, NIGHT), x, y)
    def smoke(s, x, y, f, z=20):
        k = f % 30
        if k < 24: s.put(M[f'smoke{1 + k // 8}'], x + (k // 6) % 2, y, lift=k * 2 // 3, shadow=False, z=z)
def track(t, x=9, h=15):                            # the flicked stub, t frames on: falls, bounces once, lies: across, up
    if t < 9: return x + 1.2 * t, max(0, h + 1.2 * t - .36 * t * t)
    u = min(1, (t - 9) / 8); return x + 10.8 + 6 * u, 24 * u * (1 - u)
def spark(s, x, y, t):                              # its smoke hangs in the air as one line; where it lies it flares and is out
    if t < 0: return
    px = {}
    for i in range(0, min(t, 17) * 4 + 1):
        u = i / 4; age = t - u
        if age < 1 or age > 17: continue
        qx, h = track(u); wave = (0, 0, 1, 1)[int(u + age / 4) % 4] if age > 6 else 0; c = 's' if age < 3 else 'y' if age < 9 else 'b'
        for e in range(2 if 2 < age < 12 else 1): px[round(qx) + wave, -round(h + age * .35) - e] = c
    if px: s.put(Cell(px, True), x, y, shadow=False, z=2)
    qx, h = track(t)
    if t < 17:
        if h < 9: s.light(x + qx, y + 1, 12 - h * .7, 6 - h * .3, 0)
        s.put(M['ember2'], x + qx, y + 1, lift=h, shadow=False, z=3)
    elif t < 23: n = (13, 18, 18, 15, 11, 7)[t - 17]; s.light(x + qx, y + 1, n, n // 2, 0); s.put(M['flare1' if t in (17, 21, 22) else 'flare2'], x + qx, y + 1, shadow=False, z=3)
    elif t < 27: s.put(M['spark'], x + qx, y + 1, shadow=False, z=3)
    if 25 < t < 38: s.smoke(x + qx, y - 1, t - 25)
LAMP = prop('lantern')
def shot(s, x, y, tx, ty, k, lift=13):              # k frames after the trigger: a flash of two frames, the streak, its end
    if k in (0, 1): s.put(M[f'flash{k + 1}'], x + 17 - k * 6, y, lift=lift, shadow=False, z=30)
    if k < 2:
        mx, my = x + 17, y - lift; slope = (ty - my) / (tx - mx); a = (mx + 18, tx - 14)[k]; px = {}
        for i in range(-16 - 14 * k, 9):
            q = i * slope
            for d in range(-1 if i > -8 else 0, 2 if i > -8 else 1): px[i, round(q) + d] = 'W' if i > 0 or d == 0 and i > -10 else 's' if i > -12 else 'o'
        yy = my + (a - mx) * slope; s.put(Cell(px, True), a, y + 1, lift=y + 1 - yy, shadow=False, z=40)
def idle():
    s = Night(176, 88)
    for f in range(72):
        s.frame(); s.light(52, 62, 46 + (f // 9) % 2 * 2, 21, 0)
        s.fig(player('idle', 'right', f // 18), 26, 64); s.fig(LAMP, 46, 72)
        down = breathe(M['down'], -6) if f % 72 in range(20, 56) else M['down']; d = 1 if f in range(20, 56) else 0
        s.man(down, 74, 64, [('sparkhot', 5, -14 + d)] if f in range(8, 20) else [])
        s.smoke(82, 48, f % 36)
        c = HOLD[(f // 6) % 4]
        s.man(c, 134, 64, [('stub', 5, -15)] + ([('sparkhot', 7, -14)] if f in range(44, 58) else []))
        s.smoke(146, 48, (f + 14) % 36)
    s.save(__file__, 'idle')
def special():
    s = Night(); S = 24; T = 72; W = 88; MT = 112; HIT = 140; HX, HY = 50, 64; LX, LY = 148, 66; MX = 126
    for f in range(198):
        s.frame(); k = f - T; h = f - HIT
        # the player and his lamp: he comes, sees the spark, sets the lamp down, rolls out of its light, waits, comes from behind
        if f < 16: px, py, pc = mix(188, 160, f / 16), LY - 2, player('walk', 'left', f // 3)
        elif f < 38: px, py, pc = 160, LY - 2, player('idle', 'left', f // 16)
        elif f < 50: px, py, pc = 160, LY - 2, player('lift', 'left', 1 if f < 41 or f > 47 else 0)
        elif f < 64: t = (f - 50) / 14; px, py, pc = mix(160, 98, out(t) * .5 + t * .5), mix(LY - 2, 96, t), player('roll', 'left', int(t * 8.9))
        elif f < 118: px, py, pc = 98, 96, player('idle', 'left' if f < 100 else 'right', f // 16)
        elif f < 130: t = (f - 118) / 12; px, py, pc = mix(98, 94, t), mix(96, 68, t), player('walk', 'up', f // 3)
        elif h < 0: px, py, pc = 94, 68, player('swing', 'right', 0)
        else: px, py, pc = mix(94, 106, out((h + 1) / 3)), 68, player('swing', 'right', min(3, (h + 1) // 2 + 1)) if h < 8 else player('idle', 'right', f // 16)
        held = f < 41; lx, ly, lift = (px - 9, py + 1, 5) if held else (LX + 2, LY, max(0, 5 - (f - 40) * 2))
        if k < 2: s.light(lx, LY, 38, 18, f // 8)
        elif k < 8: n = (44, 34, 26, 18, 12, 6)[k - 2]; s.light(LX, LY, n, n // 2, 1)
        if k in (0, 1): s.light(HX + 22, HY + 2, (46, 34)[k], (20, 14)[k], 1)
        if MT + 4 <= f < HIT: n = min(24, 8 + (f - MT - 4) * 6); s.light(MX + 4, HY + 4, n, n // 2 + 1, f // 8)
        if h >= 0: s.light(MX + 6, HY + 6, min(42, 26 + h * 5), 18, f // 8)
        if h >= 20: puddle(s, MX + 10, HY + 6, h - 20, 19)
        s.fig(prop('tree'), 28, HY - 1, flash=k in (0, 1)); s.fig(prop('bush'), 70, 108)
        if k < 2: s.fig(LAMP, lx, ly, lift=lift, z=2)
        else: s.lie(M['broken'], LX, LY + 1)
        if k in (2, 3): s.put(M['burst1'], LX, LY + 1, shadow=False, z=9)
        elif 4 <= k < 9: s.put(M['burst2'], LX, LY + 1, lift=(3, 5, 4, 2, 0)[k - 4], shadow=False, z=9)
        s.fig(pc, px, py, table=HERO)
        # him
        if f < 12: s.man(M['lean'], HX - 6, HY, [('stub', 5, -15)] + ([('sparkhot', 7, -14)] if 3 <= f < 10 else [])); s.smoke(HX + 6, HY - 17, f)
        elif f < 18: s.man(HOLD[0], mix(HX - 6, HX, out((f - 12) / 5)), HY, [('stub', 5, -15)])
        elif f < S: s.man(M['drop1'], HX, HY, [('stub', 5, -16)])
        elif f < S + 3: s.man(M['drop2'], HX, HY)
        elif f < S + 27: s.man(M['watch'], HX, HY)
        elif f < S + 30: s.man(M['draw'], HX, HY)
        elif k < 0: s.man(M['aim'], HX, HY)
        elif k < 2: s.man(M['aim'], HX - k, HY, flash=True)
        elif k < 9: s.man(M['kick'], HX - 2, HY)
        elif k < 13: s.man(M['aim'], HX - 1, HY)
        elif f < W: s.man(M['draw'] if k < 15 else HOLD[0], HX, HY)
        elif f < MT: t = (f - W) / (MT - W); s.man(walk(int((f - W) * .4)), mix(HX, MX, t), HY)
        elif h < 0:
            g = f - MT; fl = 'flame' if f // 4 % 2 else 'flame2'; low = 13 < g < 22
            s.man(breathe(M['match'], -4) if low else M['match'], MX, HY, [] if g < 4 else [(fl, 7, -5 if low else -6)])
        elif h < 10: s.man(M['hit'], mix(MX, MX + 8, out(h / 5)), HY, white=h == 0)
        elif h < 20: s.man(M['knees'], MX + 9, HY - (h < 12))
        elif h < 23: s.man(M['sag'], MX + 11, HY + 1)
        else: s.man(M['dead'], MX + 14, HY + 2)
        spark(s, HX, HY, f - S)
        if k >= 0: shot(s, HX, HY, LX, LY - 7, k)
        if h >= 0:
            if h < 3: s.put(slash('right', h + 1), px, py, shadow=False, z=5)
            blood(s, MX + 12, HY + 3, h, 1, 13, 0, 6)
            u = min(1, h / 8); s.put(M['flame' if f // 4 % 2 else 'flame2'], MX + 14 + 6 * u, HY + 9, lift=10 * (1 - u * u), shadow=False)
            if h >= 10:
                u = min(1, (h - 10) / 13); hat = M['hat2'] if .15 < u < .8 else M['hat']
                s.fig(hat, MX + 14 + 28 * u, HY + 2 + 4 * u, lift=(22 * (1 - u) + 40 * u * (1 - u)))
    s.save(__file__, 'special'); return s
def turned():
    s = Night(); HX, HY = 46, 60; S = 10; S1, S2 = 66, 87; LOW = 10
    for f in range(S2 + 38):
        s.frame(); PX, PY = 188, 62
        # the beast: grazes, burns, bolts, is shot, is shot again, falls
        if f < 24: bx, step = 112 + f / 4, f // 6
        elif f < 56: bx, step = 118, 0
        elif f < S1: t = (f - 56) / (S1 - 56); bx, step = 118 + 26 * t, f // 2
        elif f < S1 + 10: bx, step = 144 + 5 * out((f - S1) / 5), 1
        elif f < S2: t = (f - S1 - 10) / (S2 - S1 - 10); bx, step = 149 + 14 * t, f // 4
        else: bx, step = 163 + 7 * out((f - S2) / 6), 1
        by = 90; burning = f >= 54; fallen = f >= S2 + 5
        lift = 3 * (f // 2 % 2) if 56 <= f < S1 else 3 if abs(f - S1 - 3) < 3 else 0
        if 54 <= f < 60: lift = (3, 5, 6, 5, 3, 1)[f - 54]
        v = f // 8; held = f < 42
        if held: s.light(PX - 9, PY + 2, 34, 17, v)
        elif f < 54: t = (f - 42) / 12; s.light(mix(PX - 12, 118, t), mix(PY + 2, by, t), 30, 15, 0)
        elif not fallen: s.light(bx, by + 2, 44 if f > 56 else 52, 20, v)
        else: s.light(bx, by + 2, (38, 34, 30, 28)[min(3, (f - S2 - 5) // 4)], 15, v)
        k = f - S2 if f >= S2 else f - S1
        if k in (0, 1): s.light(HX + 22, HY + 2, (46, 34)[k], (20, 14)[k], 1)
        puddle(s, bx + 1, by + 2, f - S2 - 7, 16, 2.0)
        s.fig(prop('tree'), 24, HY - 1, flash=k in (0, 1)); s.fig(prop('bush'), 78, 106)
        # him: the gun goes after the light
        if f < 4: s.man(HOLD[0], HX, HY, [('stub', 5, -15), ('sparkhot', 7, -14)])
        elif f < S: s.man(M['drop1'], HX, HY, [('stub', 5, -16)])
        elif f < S + 3: s.man(M['drop2'], HX, HY)
        elif f < S + 21: s.man(M['watch'], HX, HY)
        elif f < S + 24: s.man(M['draw'], HX, HY)
        elif 0 <= k < 2: s.man(M['aimlow'], HX - k, HY, flash=True)
        elif 0 <= k < 8: s.man(M['kick'], HX - 2, HY)
        elif f < 48: s.man(M['aim'], HX, HY)
        elif f < S2 + 14: s.man(M["aimlow"], HX, HY)
        elif f < S2 + 17: s.man(M['draw'], HX, HY)
        else: s.man(HOLD[(f // 6) % 4], HX, HY)
        spark(s, HX, HY, f - S)
        # the player: sees it, winds up, throws, steps back out of it
        if f < 24: pc = player('idle', 'left', f // 16)
        elif f < 36: pc = player('throw', 'left', 0)
        elif f < 54: pc = player('throw', 'left', 1)
        elif f < 66: pc = player('walk', 'right', f // 3); PX += (f - 54)
        else: pc = player('idle', 'left', f // 16); PX += 12
        s.fig(pc, PX, PY, table=HERO)
        if f < 24: s.fig(LAMP, PX - 9, PY + 1, lift=5, z=2)
        elif f < 36: t = out((f - 24) / 6); s.fig(LAMP, PX - 9 + 17 * t, PY + 1, lift=5 + 9 * t, z=-2)
        elif f < 42: s.fig(LAMP, mix(PX + 8, PX - 12, out((f - 36) / 5)), PY + 1, lift=14 + 3 * ((f - 36) / 5), z=2)
        elif f < 54:
            t = (f - 42) / 12; s.fig(LAMP, mix(PX - 12, 120, t), mix(PY + 1, by, t), lift=17 * (1 - t) + 7 * t + 62 * t * (1 - t), z=4)
        if 54 <= f < 56: s.put(M['burst1'], 118, by + 1, lift=6, shadow=False, z=9)
        elif 56 <= f < 62: s.put(M['burst2'], 118, by + 1, lift=(8, 9, 7, 5, 2, 0)[f - 56], shadow=False, z=9)
        elif f >= 62: s.lie(M['broken'], 118, by)
        # the beast itself, its fire, what the shots tear out of it
        c = M['beast_dead'] if fallen else mob('grazer', step)
        if f in (54, S1 + 2, S2 + 2): c = c.flat('W')
        s.fig(c, bx, by, lift=0 if fallen else lift)
        if burning and f > 55:
            big = f < S2 + 12
            s.put(M[f'fire{1 + f // 3 % 3}' if big and not fallen else f'fire{1 + f // 4 % 2}s'], bx - (3 if not fallen else 4), by + 1, lift=(10 if not fallen else 8) + lift, shadow=False)
            if fallen and f > S2 + 14: s.smoke(bx - 2, by - 16, f)
            if not fallen and f % 4 < 3: s.put(M['ember'], bx - 12 - f % 4 * 3, by, lift=12 + f % 4 * 2, shadow=False)
        if 0 <= k < 2: shot(s, HX, HY, bx - 4, by - 6, k, LOW)
        blood(s, 152, by + 2, f - S1 - 2, 1, 8, 1, 5); blood(s, 171, by + 2, f - S2 - 2, 1, 8, 3, 6)
    s.save(__file__, 'turned'); return s
def look(s, name, frames, crop=None, k=6, cols=3):
    fs = [s.frames[i].crop(crop) if crop else s.frames[i] for i in frames]; w, h = fs[0].size
    o = Image.new('RGB', (cols * (w + 2), -(-len(fs) // cols) * (h + 2)), (255, 0, 255))
    for j, i in enumerate(fs): o.paste(i, (j % cols * (w + 2), j // cols * (h + 2)))
    o.resize((o.width * k, o.height * k), 0).save(name)
if __name__ == '__main__':
    pick = sys.argv[1:] or ['idle', 'special', 'turned']
    for n in pick: globals()[n]()
