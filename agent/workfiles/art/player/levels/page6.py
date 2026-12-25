# page6.py [<clip regex>]: page 6: the roll toward us and away (before, a the ball, c the leap), the flame of level 3, the foe he rolls through at level 5, iframes and armor -> agent/scratch/player/page6/<clip>.png
import re, sys
from concurrent.futures import ProcessPoolExecutor
import page5
from page5 import *
import hood
OUT = os.path.abspath(f'{HOME}/../../../../scratch/player/page6'); OLD = os.path.abspath(f'{HOME}/../../../../scratch/player/roll2')
class Roller(page5.Worn):                            # take: old (the last page's), a, c; he rolls any way
    take = 'a'
    def at(s, level):
        if s.act != 'roll': return super().at(level)
        if s.take == 'old':
            if OLD not in sys.path: sys.path.insert(0, OLD)
            import opencoat_before as before; return before.wear('roll', s.dir, s.i, level)
        return oc.rolled(s.dir, s.i, level, s.take == 'c')
    def tumble(s, dx=0, dy=0, dust=True):            # 27 ticks, 2.5 px a tick as in game: 14 frames, 67 px
        s.dir = 'right' if dx > 0 else 'left' if dx < 0 else 'down' if dy > 0 else 'up'; s.act, s.arc = 'roll', None; s.solid = False
        if dust: s.c.dust(s.x, s.y, 5, s.f)
        for k in range(14):
            s.i = min(8, k * 2 // 3); s.x += dx * 67 / 14; s.y += dy * 67 / 14; s.lift = max(0, 6 - abs(k - 2.2) * 2.4) if s.take == 'c' and s.dir in ('up', 'down') else 0
            if k == 9 and dust: s.c.dust(s.x, s.y, 4, -s.f)
            yield
        s.solid = True; s.lift = 0; s.act = 'idle'
FLAME = [cut(t * 16, 48 * 16, 16, 16) for t in (30, 31, 32)]; LICK = [cut(t * 16, 48 * 16, 16, 16) for t in (28, 29)]; SIGN = cut(24 * 16, 48 * 16, 16, 16)
def lit(c): return Cell(c.px, True)
class Fire:                                          # his boots strike it as he leaps: sparks, a lick, the game's own flame; it sinks and goes out in smoke, the grass under it dark for a while
    def __init__(s, c, x, y, life=45): s.c, s.x, s.y, s.t, s.life, s.had = c, x, y, 0, life, set(); c.burst('spark', x, y, 1, 7, 1.7, None, 360, lift=1.3, life=9); c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1; k = s.t; left = s.life - k
        if 3 < k < s.life + 40 and not (k > s.life + 20 and k % 2): sc.flat(Cell({(a, b): 'w' if abs(a) < 2 and b == 0 else 'g' for a in range(-4, 5) for b in (-1, 0, 1) if abs(a) + abs(b) * 2 < (5 if k < s.life + 25 else 3)}), s.x, s.y)
        if left < 0: return
        if left == 0: s.c.puff(s.x, s.y, 3, 3, 'uw', 14, vu=.5); s.c.rise_('ember', s.x, s.y, 3, 3, 2, 1, 16); return
        q = LICK[k // 2 % 2] if k < 5 or left < 6 or 9 < left < 13 else FLAME[k // 2 % 3]; sc.put(lit(q), s.x, s.y, shadow=False, z=s.y)
        if k % 7 == 3 and left > 8: s.c.rise_('ember', s.x, s.y, 8, 1, 2, .8, 14)
    def meets(s, foe): return 3 < s.t < s.life and id(foe) not in s.had and abs(foe.x - s.x) < 9 and abs(foe.y - s.y) < 7
def burn(c, foe, stacks=1, life=90, hp=[1.0]):       # as the game shows it: a flame on its body, the sign over it, the thin bar that runs down
    t0 = c.t; h = [getattr(foe, 'left', 1.0)]; foe.flash = 2; c.burst('ember', foe.x, foe.y + 1, 6, 9, 1.8, None, 360, lift=1.5, life=16)
    def d(sc, t):
        k = t - t0
        if foe.hidden: return
        if k >= life: foe.left = h[0]; return
        h[0] = max(0, h[0] - .0045); z = foe.y + 4; drop = max(0, 3 - k // 1); y0 = -19
        sc.put(lit(FLAME[k // 2 % 3]), foe.x + (k // 3 % 2), foe.y, lift=5 + foe.lift, shadow=False, z=z)
        bar = {(a - 7, y0): 'r' if a < 14 * h[0] else 'k' for a in range(14)}; sc.over(Cell({**{(a, b + e): 'k' for a, b in bar for e in (-1, 1)}, **bar}, True), foe.x, foe.y); sc.over(lit(SIGN), foe.x, foe.y + y0 - 3 - drop)
        if k % 5 == 0: c.rise_('ember', foe.x, foe.y, 10, 1, 4, .8, 14)
    c.each.append(d)
def lanes(take, dirs, slow=1):                       # levels 1 to 5 side by side, down the field and up again
    c = Field(w=190, h=112); M = [Roller(c, l, 22 + 36 * k, 36, 'down') for k, l in enumerate((1, 2, 3, 4, 5))]
    for m in M: m.take = take
    def one(m):
        yield from m.stand(8, 'down'); yield from m.tumble(0, 1); yield from m.stand(12, 'down'); m.dir = 'up'; yield from m.stand(6, 'up'); yield from m.tumble(0, -1); yield from m.stand(12, 'up')
    return c.film(*[one(m) for m in M], n=66)
def held(take):                                      # each frame of the roll held, big: level 1, 3, 5 toward us, then away
    o = []
    for d in ('down', 'up'):
        for i in range(9):
            im = Image.new('RGB', (120, 34), RGB['l']); p = im.load()
            for k, l in enumerate((1, 3, 5)):
                m = Roller.__new__(Roller); m.act, m.dir, m.i, m.take = 'roll', d, i, take; q = m.at(l) if not (take == 'old' and l == 1) else oc.bare('roll', d, i)
                for (x, y), c in q.items():
                    if 0 <= 20 + k * 40 + x < 120 and 0 <= 30 + y < 34: p[20 + k * 40 + x, 30 + y] = RGB[c]
            o.append(im)
    return o
def chase(foe, m, speed): foe.speed = speed; foe.way = lambda: (m.x, m.y)
EV = []                                              # (frame, what) for the sound
def flame3(style='a', night=False):
    from fire import Strike, catch
    c = Field(w=190, h=112, night=night); m = Roller(c, 3, 78, 40, 'down'); a = Foe(c, 80, 8); b = Foe(c, 4, 101); F = []; at = []
    def watch(sc, t):
        if night: c.light(m.x, m.y - 4, 30)
        for f in F:
            for g in (a, b):
                if f.meets(g): f.had.add(id(g)); f.flare = 1; catch(c, g, f); EV.append((len(c.sc.frames), 'catch')); keys.say('It steps in: one stack of burn')
    def leap(dx, dy): at.append(len(c.sc.frames)); EV.append((at[-1], 'strike')); keys.stick(dx, dy); F.append(Strike(c, m.x, m.y, (dx, dy), style, 3)); yield from m.tumble(dx, dy); keys.stick()
    def go():
        c.each.append(watch); keys.say('Level 3: he leaps, a small fire stays'); chase(a, m, .75); yield from m.stand(6, 'up'); yield from leap(0, .92); yield from m.stand(24, 'up'); a.way = None; yield from m.stand(16, 'up')
        keys.say('The next one comes'); chase(b, m, .8); m.dir = 'left'; yield from m.stand(12, 'left'); yield from leap(1, 0); yield from m.stand(33, 'left'); keys.say('Too late: only the burnt ground is left'); yield from m.stand(26, 'left'); b.way = None; yield from m.stand(26, 'left')
    return hood.roll_keys(c.film(go(), n=190), at)
def through5(style='a', night=False):
    from fire import Strike, catch
    c = Field(w=190, h=112, night=night); m = Roller(c, 5, 36, 66, 'right'); a = Foe(c, 92, 66); b = Foe(c, 118, 40); F = []; at = []; done = set()
    def watch(sc, t):
        if night: c.light(m.x, m.y - 4, 30)
        for g in (a, b):
            if m.act == 'roll' and 1 <= m.i <= 6 and id(g) not in done and abs(m.x - g.x) < 9 and abs(m.y - g.y) < 9: done.add(id(g)); catch(c, g, way=dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))[m.dir]); EV.append((len(c.sc.frames), 'through')); keys.say('Through it untouched: it burns')
    def leap(dx, dy): at.append(len(c.sc.frames)); EV.append((at[-1], 'strike')); keys.stick(dx, dy); F.append(Strike(c, m.x, m.y, (dx, dy), style, 5)); yield from m.tumble(dx, dy); keys.stick()
    def go():
        c.each.append(watch); keys.say('Level 5: he rolls through a foe'); chase(a, m, .9); yield from m.stand(12, 'right'); yield from leap(1, 0); a.way = None; yield from m.stand(14, 'left'); chase(b, m, .9); keys.say('Up and down the same'); yield from m.stand(6, 'up'); b.way = None
        if abs(m.x - b.x) > 3: yield from m.go(b.x - m.x, 0)
        yield from m.stand(4, 'up'); yield from leap(0, -.9); keys.say('The fire where he leapt stays too'); yield from m.stand(80, 'down')
    return hood.roll_keys(c.film(go(), n=190), at)
SAFE = (17, 18, 19, 20, 21); HARM = (20, 19, 18, 17, 16)      # ticks of the roll's 27 nothing hits him; what is left of a blow of a heart (20)
def numbers():
    c = Field(w=190, h=112); M = [Roller(c, l, 22 + 36 * k, 84, 'up') for k, l in enumerate((1, 2, 3, 4, 5))]; tick = [None]; pop = [None]
    def hud(sc, t):
        for k, m in enumerate(M):
            X = 22 + 36 * k - 14; q = {(a, b): 'k' for a in range(-1, 28) for b in range(-1, 4)}; q.update({(a, b): 'y' if 3 <= a < 3 + SAFE[k] else 'n' for a in range(27) for b in range(3)})
            if tick[0] is not None: q.update({(min(26, tick[0]), b): 'W' for b in range(-1, 4)})
            sc.over(Cell(q, True), X, 101)
    c.each.append(hud)
    def go():
        keys.say('Pale: nothing hits him in the roll')
        for _ in range(14): yield
        for k in range(14): tick[0] = k * 2; yield
        for _ in range(16): yield
        tick[0] = None; keys.say('The same blow, less of it a level')
        for _ in range(8): yield
        for m in M: struck(c, m, 1); m.dir = 'down'
        c.stop = 1; pop[0] = c.t
        for _ in range(46): yield
    def struck(c, m, way): m.flash = 3; c.burst('blood', m.x, m.y + 1, 10, 4, 1.8, 90, 120, lift=1.2)
    def one(m): yield from m.stand(14, 'up'); yield from m.tumble(0, -.6); yield from m.stand(80, 'down')
    fr = c.film(go(), *[one(m) for m in M], n=112); t1 = 54
    for i, im in enumerate(fr):
        if i >= t1:
            for k, h in enumerate(HARM): s = f'{h}'; keys.write(im, 22 + 36 * k - keys.width(s) // 2, 16 - min(6, i - t1) + 4, s, RGB['W'])
        for k in range(5): keys.write(im, 22 + 36 * k - 1, 106, str(k + 1), RGB['k'])
    return fr
SCENES = {**{f'lanes_{t}': (lambda t=t: lanes(t, 0)) for t in ('old', 'a', 'c')}, **{f'held_{t}': (lambda t=t: held(t)) for t in ('old', 'a', 'c')}, 'numbers': numbers, **{f'{n}_{st}{"_night" if nt else ""}': (lambda f=f, st=st, nt=nt: f(st, nt)) for n, f in (('flame3', flame3), ('through5', through5)) for st in 'abc' for nt in (False, True)}}
def one(n):
    random.seed(7); EV.clear(); fr = SCENES[n](); fr = keys.under(fr, {c: q[:3] for q, c in BACK.items()}) if n[:4] in ('flam', 'thro', 'numb') else fr; w, h = fr[0].size; cols = 20; o = Image.new('RGB', (cols * w, -(-len(fr) // cols) * h))
    for i, f in enumerate(fr): o.paste(f, (i % cols * w, i // cols * h))
    o.save(f'{OUT}/{n}.png'); open(f'{OUT}/{n}.ev', 'w').write(' '.join(f'{a}:{b}' for a, b in EV)); return f'{n}: {len(fr)} frames {w}x{h}'
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); rx = sys.argv[1] if len(sys.argv) > 1 else '.'; os.nice(5)
    with ProcessPoolExecutor(4) as ex: print('\n'.join(ex.map(one, [n for n in SCENES if re.search(rx, n)])))
