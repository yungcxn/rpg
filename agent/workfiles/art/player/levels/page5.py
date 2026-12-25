# page5.py [<clip regex>]: the clips of page 5, The Open Coat alive: tables of his moves, three level ups, six passives -> agent/scratch/player/page5/<clip>.png, a strip each (its .txt: frames w h cols)
import re, sys
from concurrent.futures import ProcessPoolExecutor
from him import *
import him, his_arms, opencoat as oc
from his_clips import CLIPS
from his_arms import behind, phase_of
OUT = os.path.abspath(f'{HOME}/../../../../scratch/player/page5'); KIT = os.path.abspath(f'{HOME}/../../../../scratch/player/kit5'); ACT = dict(walk='move')
class Worn(Man):                                     # him in the kit's coat; new: a level he changes to, shown where mask(x, y) says so; calm: his coat hangs still
    mask = None; new = 0; tintf = None
    def __init__(s, c, level, x, y, dir='right'): super().__init__(c, None, level, x, y, dir)
    def at(s, level): n = ACT.get(s.act, s.act); return oc.wear(n, s.dir, s.i % CLIPS[n][s.dir][2], level)
    def look(s):
        q = dict(s.at(s.level))
        if s.mask: a = s.at(s.new); q = {p: (a if s.mask(*p) else q).get(p) for p in set(a) | set(q)}; q = ink({p: c for p, c in q.items() if c})
        return Look(q)
    def draw(s, sc):
        if s.hidden: return
        q = s.look().body; B = blade(s.arc, s.dir, s.ph) if s.arc else {}
        if B:
            i = s.i; dx, dy = his_arms.HOLD.get((s.arc, 'right' if s.dir == 'left' else s.dir, i, False, s.level), (0, 0)); dx = -dx if s.dir == 'left' else dx; B = {(x + dx, y + dy): c for (x, y), c in B.items()}
        low = B and behind(s.arc, s.dir, s.ph); px = {**(B if low else {}), **q}
        sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / 9) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: px = {p: 'W' if v != 'k' else 'k' for p, v in px.items()}
        sc.put(Cell(px), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .5)
        if B and not low: sc.put(Cell(B, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .55)
        for g in s.over: g(sc, s)
def scrap(tone, n, seed=0):                          # a torn bit of cloth as it turns: four shapes
    P = (((0, 0), (1, 0), (2, 0), (1, 1), (2, 1), (3, 1)), ((0, 0), (1, 0), (1, 1), (2, 1)), ((0, 0), (0, 1), (1, 1), (1, 2), (0, 2)), ((0, 1), (1, 1), (2, 0), (3, 0), (1, 0)))[(n // 3 + seed) % 4]; return ink({p: tone for p in P})
def fly(c, x, y, up, vx, vu, tone, life=22, vy=0, seed=0, fall=.12):     # a scrap on its way, it turns as it goes and lies a while
    s = [x, y, up, vx, vu, 0]
    def d(sc, t):
        s[5] += 1
        if s[5] > life: return
        if s[2] > 0: s[0] += s[3]; s[1] += vy; s[2] = max(0, s[2] + s[4]); s[4] -= fall; s[3] *= .96
        sc.put(Cell(scrap(tone, s[5] if s[2] > 0 else 0, seed)), s[0], s[1], lift=s[2], shadow=False, z=s[1] + 2)
    c.each.append(d)
TONES = {1: 'riw', 2: 'urw', 3: 'urw', 4: 'uwr', 5: 'ruw'}      # what the coat of a level is made of: outside, a fold's light or lining, shade
def swirl(c, m, l, n=22):                            # a. the new coat goes round him: a sheet from his hand that winds in on him; he turns in it
    t0 = c.t; A, L, S = TONES[l]
    def sheet_(front):
        k = (c.t - t0) / n; R = lerp(15, 8, EASE(k) if callable(EASE) else k * k * (3 - 2 * k)); head = -150 + 560 * k; long_ = 230 * min(1, 3 * k + .25, 3.2 * (1 - k) + .15); q = {}
        for j in range(int(long_ * 1.2)):
            a = math.radians(head - j / 1.2); u = j / 1.2 / max(1, long_); z = math.sin(a)
            if (z > 0) != front: continue
            x = round(R * (1 + .15 * u) * math.cos(a)); base = z * R * .34; top = -17 + 5 * u + 1.4 * math.sin(u * 9 - c.t * .6); bot = -2 - 6 * u * (1 - k) + 1.6 * math.sin(u * 13 + c.t * .8)
            for y in range(round(top), round(bot) + 1):
                f = math.sin(j / 1.2 * .19 + y * .12); q[x, round(y + base)] = L if y >= round(bot) - 1 and A != 'r' else S if f > .55 or not front else A
        return ink(q)
    def back(sc, t):
        if t - t0 < n: sc.put(Cell(sheet_(False)), m.x, m.y, lift=m.lift, shadow=False, z=m.y - 1)
    def fore(sc, s):
        if c.t - t0 < n: sc.put(Cell(sheet_(True)), m.x, m.y, lift=m.lift, shadow=False, z=m.y + 3)
    c.each.append(back); m.over.append(fore)
    for k in range(n):
        m.dir = ('down', 'left', 'up', 'right')[k * 5 // n % 4]; m.act = 'idle'
        if k == n // 2: m.set_level(l)
        yield
    m.over.remove(fore); m.dir = 'down'
def snap(c, m, power=1.0):                           # it falls into place: a ring of dust off the grass
    for a in range(0, 360, 45): c.dust(m.x + 8 * math.cos(math.radians(a)), m.y + 3 * math.sin(math.radians(a)), 2, 1 if math.cos(math.radians(a)) > 0 else -1)
def thrown(c, m, l): m.lift = 0; yield from swirl(c, m, l); snap(c, m); m.sq = 1; yield from m.stand(2, 'down')
def sewn(c, m, l, n=34):                             # b. his own red thread runs round him from the boots up; behind it the new coat stands
    t0 = c.t; m.new = l; top = 27
    def thread(sc, s):
        k = (c.t - t0) / n; h = 2 - k * top; q = {}; front = {}
        for j in range(150):
            u = j / 150; a = math.radians(k * 1700 - j * 3.4); r = 11 + 5 * u + 5 * max(0, .15 - k); y = h + 1 + u * 9 + math.sin(a) * 3.2
            if math.sin(a) > -.1: front[round(r * math.cos(a)), round(y)] = 'r' if j % 9 else 'i'
        for j in range(70):                             # a second turn above it, tighter, already pulled in
            a = math.radians(k * 1700 + 180 - j * 4)
            if math.sin(a) > -.05: front[round((9.5 + j / 70) * math.cos(a)), round(h + 5 + j / 70 * 3 + math.sin(a) * 2.6)] = 'r'
        for x in range(-8, 9, 3):                       # stitches where old and new meet
            if (x, round(h) + 1) in s.at(s.new): front[x + int(k * 40) % 3, round(h) + 1] = 'W'
        a = math.radians(k * 1700)
        if math.sin(a) > -.1: x, y = round(11 * math.cos(a)), round(h + 1 + 3.2 * math.sin(a)); front.update({(x, y): 'W', (x + 1, y): 'W', (x + 2, y - 1): 'y'})
        sc.put(Cell(front, True), m.x, m.y, shadow=False, z=m.y + 3)
    m.over.append(thread)
    for k in range(n):
        cut_ = 2 - k / n * top; m.mask = lambda x, y, c_=cut_: y > c_ + (x % 3 == 0); m.act = 'idle'
        if k % 5 == 0: c.burst('spark', m.x + random.choice((-7, 7)), m.y + 2, max(1, -cut_), 1, 1, lift=.8, life=8)
        yield
    m.mask = None; m.set_level(l); m.over.remove(thread); snap(c, m); yield from m.stand(3, 'down')
def gust(c, m, l, n=30):                             # c. the wind takes the old off him in scraps, the new one stands in it
    t0 = c.t; m.new = l; old = TONES[m.level]; m.dir = 'left'; m.act = 'idle'; S = [(random.randrange(-40, 150), random.randrange(24, 92), random.randrange(3, 7), random.randrange(16)) for _ in range(26)]
    def air(sc, t):
        k = t - t0
        if k > n + 8: return
        for x, y, v, w in S:
            if k < w // 2: continue
            X = x + (k - w // 2) * v * 1.5; L = v * 3; sc.flat(Cell({(a, round(1.6 * math.sin((X + a) * .06))): 'W' if a > L - 4 else 'y' for a in range(L)}, True), X, y)
    c.each.append(air)
    for k in range(n + 6):
        x_ = 14 - max(0, k - 5) / (n - 5) * 30; m.mask = (lambda x, y, c_=x_: x > c_ + 1.5 * math.sin(y * .9)); m.act = 'run' if 4 < k < n + 2 else 'idle'; m.i = 4 if m.act == 'run' else 0; m.vx = 0
        if k > 5 and k < n and k % 2 == 0: fly(c, m.x + 4, m.y + 1, random.randrange(6, 20), 3.2 + random.random() * 2, .5 + random.random() * .8, old[k // 2 % 2], 26, random.uniform(-.4, .4), k)
        yield
    m.mask = None; m.set_level(l); snap(c, m); yield from m.stand(4, 'left')
def climb(rise):
    random.seed(4); c = Field(w=128, h=72); m = Worn(c, 1, 64, 52, 'down'); end = []
    def go():
        yield from m.stand(16)
        for l in (2, 3, 4, 5): MARKS.append(c.t); yield from rise(c, m, l); yield from m.stand(26, 'down')
        yield from m.stand(12, 'right'); yield from m.stand(12, 'up'); yield from m.stand(12, 'left'); end.append(c.t)
    del MARKS[:]; return c.film(go(), n=330)[:end[0]]
MARKS = []
def moves(clip, n):                                  # levels 1 to 5 across, four sides down
    o = []
    for i in range(n):
        im = Image.new('RGB', (180, 144), RGB['l']); p = im.load()
        for r, d in enumerate(('down', 'right', 'up', 'left')):
            for l in (1, 2, 3, 4, 5):
                X, Y = l * 36 - 18, r * 36 + 31; [p.__setitem__((X + a, Y + b), RGB['g']) for a in range(-8, 9) for b in (0, 1)]
                for (x, y), c in oc.wear(clip, d, i, l).items():
                    if 0 <= X + x < 180 and 0 <= Y + y < 144: p[X + x, Y + y] = RGB[c]
        o.append(im)
    return o
def blows(w, clips):                                 # a weapon's blows on end: levels 1, 3, 4, 5 across, three sides down
    sys.path.insert(0, KIT); from weapons import held; o = []
    for n in clips:
        for i in (0, 1, 1, 2, 3, 3):
            im = Image.new('RGB', (4 * 64, 3 * 60), RGB['l']); p = im.load()
            for r, d in enumerate(('down', 'right', 'up')):
                for k, l in enumerate((1, 3, 4, 5)):
                    X, Y = k * 64 + 32, r * 60 + 42; [p.__setitem__((X + a, Y + b), RGB['g']) for a in range(-8, 9) for b in (0, 1)]
                    for (x, y), c in held(w, n, d, i, l).items():
                        if 0 <= X + x < 256 and r * 60 <= Y + y < r * 60 + 60: p[X + x, Y + y] = RGB[c]
            o.append(im)
    return o
WEAPONS = dict(hedgecutter=('swing', 'back', 'chop'), bridgebreaker=('swing', 'sweep', 'cleave'), dreck=('shiv', 'shiv_low', 'plunge'), shears=('shears_cross', 'shears_back', 'shears_snap'), fallow=('reap', 'back_reap', 'spin'), boulderhead=('boulderhead_swing', 'boulderhead_back', 'boulderhead_slam'), reach=('reach_jab', 'reach_thrust', 'reach_rake'))
from page5_passives import PASSIVES                  # noqa: the six passive scenes
SCENES = {**{f'moves_{n}': (lambda n=n, k=k: moves(n, k)) for n, k in (('move', 6), ('run', 6), ('roll', 9))}, **{f'blows_{w}': (lambda w=w, v=v: blows(w, v)) for w, v in WEAPONS.items()},
    'up_a': lambda: climb(thrown), 'up_b': lambda: climb(sewn), 'up_c': lambda: climb(gust), **PASSIVES}
def one(n):
    fr = SCENES[n](); fr = keys.under(fr, {c: q[:3] for q, c in BACK.items()}) if n.startswith('p') else fr; fr = fr + [fr[-1]] * ({'u': 320, 'p': 200}.get(n[0], 0) - len(fr)); w, h = fr[0].size; cols = 40; o = Image.new('RGB', (w * min(cols, len(fr)), h * -(-len(fr) // cols)))
    [o.paste(f, (i % cols * w, i // cols * h)) for i, f in enumerate(fr)]; o.save(f'{OUT}/{n}.png'); open(f'{OUT}/{n}.txt', 'w').write(f'{len(fr)} {w} {h} {cols} {" ".join(map(str, MARKS)) if n.startswith("up") else ""}\n'); return f'{n} {len(fr)}'
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); rx = sys.argv[1] if len(sys.argv) > 1 else '.'; os.nice(5)
    with ProcessPoolExecutor(4) as ex: print(' | '.join(ex.map(one, [n for n in SCENES if re.search(rx, n)])))
