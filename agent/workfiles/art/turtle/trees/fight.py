# fight.py: what the four scenes share: him as an actor of the mob kit, the foes, torn waves of sound, bent grass, flying teeth
from pose import *
MOBS = D + '/../../mobs/roster/'
BONE = frames(MOBS + 'skeleton/fight.py'); GOB = frames(MOBS + 'goblins/fight.py'); OUT = D + '/../../../../scratch/turtle-trees/'
def h(*k):  # a number 0 .. 1 out of whole ones, the same every run
    v = 2166136261
    for q in k: v = (v ^ (int(q) & 0xffffffff)) * 16777619 & 0xffffffff; v ^= v >> 13
    return (v * 2654435761 & 0xffffffff) / 2 ** 32
def inn(t): t = max(0, min(1, t)); return t ** 3
def both(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
class Him(Act):
    def __init__(s, c, x, y, face): super().__init__(c, {}, x, y, face); s.look = None; s.lit, s.has, s.n, s.jolt, s.bare = set(), set(range(5)), 0, 0, False; c.acts.append(s)
    def cell(s):
        if s.look: a = s.look() if callable(s.look) else s.look
        else: a = body(s.dir, 3, s.c.t // 6, s.has, s.lit, bare=s.bare)
        if s.jolt > 0: a = moved(a, (1, -1)[s.jolt % 2]); s.jolt -= 1
        return a
    def rest(s, n):
        s.look = None
        for _ in range(n): yield
    def go(s, x, y, speed=.8, turn=True, slow=4):
        if turn: s.dir = 'right' if x > s.x else 'left'
        while math.hypot(x - s.x, y - s.y) > speed:
            d = math.hypot(x - s.x, y - s.y); s.x += (x - s.x) / d * speed; s.y += (y - s.y) / d * speed; s.n += 1
            s.look = walk(s.dir, s.n, slow=slow, has=s.has, lit=s.lit, bare=s.bare); yield
        s.look = None
    def turn(s, *faces, each=3):  # through his drawn sides, heavy: he hangs on the first
        for j, f in enumerate(faces):
            s.dir = f; s.look = None
            for q in range(each + (j == 0)): yield
    def hold(s, n, look):
        for i in range(n): s.look = look(i) if callable(look) else look; yield
def ringing(c, x, y, way, n=9, big=1):  # a struck note leaves the tooth: three torn slivers, never a whole ring
    def d(t):
        r = (3 + t * 2.2) * big; px = {}
        for k, (a, w) in enumerate(((-38, 13), (4, 17), (44, 11))):
            if t < n - k:
                for q in range(-w, w + 1, 2):
                    g = math.radians((0 if way > 0 else 180) + (a + q) * (1 if way > 0 else -1)); th = (3 if abs(q) < w * .5 else 2) if t < n - 3 else 1
                    for e in range(th): px[round(math.cos(g) * (r - e)), round(math.sin(g) * (r - e) * .8)] = 'W' if e == 0 and t < n - 3 else 's'
        c.sc.over(Cell(ink(px) if t < n - 2 else px, True), x, y)
    c._add(n, d)
class Grass:  # blades the waves lay down, each comes up again by itself
    def __init__(s, c, y0, y1, x0=0, x1=208): s.c, s.b = c, [(x0 + int(h(j, 1) * (x1 - x0)), y0 + int(h(j, 2) * (y1 - y0)), h(j, 3)) for j in range((x1 - x0) * (y1 - y0) // 46)]; s.down = {}; c.each.append(s.draw)
    def press(s, test, way=1, n=46):
        for b in s.b:
            if test(b[0], b[1]): s.down[b] = s.c.t, way, n + int(b[2] * 26)
    def draw(s, sc, t):
        px = {}
        for (x, y, r), (t0, way, n) in s.down.items():
            a = t - t0
            if a < n:
                l = round((3 + r * 4) * min(1, a / 2 + .4)) if a < n - 14 else 2
                for q in range(l): px[x + way * q, y - (0 if q < l - 1 or a < n - 14 else 1)] = 'g'
        sc.flat(Cell(px), 0, 0)
def clod(c, x, y, n=5, k=0, t='uuw', far=9, high=13, life=16):  # torn earth thrown up
    def d(t_):
        px = {}
        for j in range(n):
            a = h(k, j, 7) * 2 - 1; v = .6 + h(k, j, 8) * .4; q = t_ / life; X = a * far * q * 1.6; Y = -4 * high * v * q * (1 - q)
            if q < v:
                for u in range(2 + (h(k, j, 9) > .5)):
                    for w in range(2): px[round(X) + u, round(Y) - w + round(h(k, j, 5) * 3)] = t[0] if w else t[1]
        c.sc.put(Cell(ink(px)), x, y, shadow=False, z=2)
    c._add(life, d)
def bone_hit(c, f, by, push=10): f.hurt(by, push, blood=False); c.spark(f.x, f.y - 13)
def wide(clip, name, pick=None, k=3):  # save, and a look sheet of chosen frames
    clip.sc._close(); fr = clip.sc.frames; w, hh = fr[0].size; st = Image.new('RGB', (w * len(fr), hh))
    for i, f in enumerate(fr): st.paste(f, (i * w, 0))
    st.save(f'{OUT}{name}.png'); pick = pick or list(range(0, len(fr), max(1, len(fr) // 15)))[:15]
    o = Image.new('RGB', (3 * (w + 2), -(-len(pick) // 3) * (hh + 2)), (255, 0, 255))
    for j, i in enumerate(pick): o.paste(fr[min(i, len(fr) - 1)], (j % 3 * (w + 2), j // 3 * (hh + 2)))
    o.resize((o.width * k, o.height * k), 0).save(f'{OUT}{name}_look.png'); print(name, len(fr), 'frames', pick)
