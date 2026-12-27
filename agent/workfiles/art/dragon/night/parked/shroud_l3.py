"""shroud_l3: The Night Lining. his cloak has no inside: it is a hole, and through it stands the night, one sky for both wings, still on the screen while the cloak moves over it; a thin red hem. and the hole leaks: a star falls out of it now and then and goes out in the grass
at rest the folded cloak stands open in one or two wide wedges (WEDGE), the night with its stars in them. 1 the hour after sunset, purple, a few stars; 2 night, the pale band begins; 3 the whole sky: the band from wing to wing, and a shooting star that crosses the window, leaves it over the hem and falls into the world"""
from night import *
import head as head_
PALE = 'white', 'pink', 'red'
COATS = ('black', 'white', 'pink')
def dot(x, y, big):
    """a star: 0 two px, 1 a small cross, 2 a flare"""
    o = {(x, y): 'W'}
    if big == 0: o[x + 1, y] = 'y'
    if big == 1: o.update({(x + a, y + b): 'y' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))})
    if big > 1: o.update({(x + a, y + b): 'W' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}); o.update({(x + a, y + b): 'y' for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2))})
    return o
# x, y on the screen from his feet; its size at rest; the frame it flares at (None: never)
STARS = {
 True: [(-34, -61, 1, 48), (-24, -56, 0, None), (-39, -53, 0, None), (-31, -48, 1, 51), (-16, -58, 1, None), (-24, -38, 1, 54), (-36, -40, 0, None), (-13, -46, 0, None), (-30, -30, 1, 57), (-12, -30, 0, None), (-18, -23, 1, 60), (-39, -46, 1, 63), (-20, -48, 0, None),
        (-22, -12, 1, 76), (-15, -8, 1, 6), (-19, -4, 0, None), (-9, -14, 0, None), (-8, -6, 1, 27), (1, -10, 0, 16), (5, -15, 1, 83)],
 False: [(-38, -57, 1, 48), (-31, -48, 1, 51), (-41, -45, 0, None), (-25, -54, 0, None), (-35, -36, 0, None), (-25, -33, 1, 54), (38, -53, 1, 63), (30, -44, 1, 57), (40, -41, 0, None), (34, -33, 1, 60), (25, -50, 0, None), (24, -28, 0, None), (-16, -34, 0, None), (16, -36, 1, None),
         (-16, -14, 1, 14), (-14, -5, 0, None), (-9, -10, 1, 27), (14, -13, 0, None), (16, -6, 1, 6), (9, -8, 1, 78), (11, -17, 0, None)]}
WAY = {True: ((-11, -60), (-41, -44), (-55, 0)), False: ((-22, -52), (-45, -46), (-52, 3))}      # the shooting star: in the window, over the hem, the grass
SCALE = {1: .72, 2: .88, 3: 1}; LEAVES, LANDS = 57, 65
def flare(q, at_): a = (q.t - at_) % LOOP; return 0 if a >= 9 else 2 if 2 <= a < 6 and q.lv > 1 else 1
def shot(q, t):
    """where the shooting star is"""
    a, b, c = ((x * SCALE[q.lv], y * SCALE[q.lv]) for x, y in WAY[q.side])
    if t < LEAVES: return mix(a, b, clamp((t - 48) / (LEAVES - 48)))
    k = clamp((t - LEAVES) / (LANDS - LEAVES)); return mix(b[0], c[0], k), mix(b[1], c[1], k ** 1.7)
def sky(q):
    """the one night of a view: a letter for each place of the screen"""
    key = q.side, q.lv, q.t, q.w, q.coat
    if key in SKY: return SKY[key]
    put = {}; lv = q.lv; pale = q.coat in PALE
    for i, (x, y, big, f) in enumerate(STARS[q.side]):
        if y < -21: x, y = round(x * SCALE[lv]), round(y * SCALE[lv])
        if lv < 3 and f is None and i % 2: continue
        put.update(dot(x, y, max(flare(q, f) if f is not None else 0, big if lv > 1 else 0)))
    if lv > 2 and 48 <= q.t < LEAVES + 6:
        for i in range(18):
            x, y = shot(q, q.t - i * .3); c = 'WWWWyyyyyybbbbbbbb'[i]; put[round(x), round(y)] = c
            if i < 8: put[round(x), round(y) + 1] = c
    def at(x, y):
        if (x, y) in put: return put[x, y]
        a = soft(x * .36 + 60, y * .36 + 90, 3)
        if y > -21: return 'b' if not pale and a > .68 else 'p' if a > .34 else 'n'                      # the folds
        if lv == 1: return 'p' if a > .4 else 'n'
        d = ((x + 44) * .8 - (y + 66) * .6 if q.side else (y + 45 - .3 * x) * .9) / ((6, 8, 9.5)[lv - 1]) + (soft(x * .6 + 30, y * .6 + 70, 8) - .5) * 1.1
        if abs(d) < (0, .24, .3)[lv - 1]: return 'y' if lv == 3 and soft(x * .7 + 9, y * .7 + 80, 5) > .42 else 'b'
        if abs(d) < (0, .5, .62)[lv - 1]: return 'b' if lv == 3 and soft(x * .7 + 9, y * .7 + 80, 6) > .5 else 'p'
        return 'p' if abs(d) < 1.1 or a > (.6 if q.side else .48) else 'n'
    SKY.clear(); SKY[key] = at; return at
SKY = {}
WEDGE = {True: {1: ((.62, .24, .3),), 2: ((.32, .15, .34), (.74, .2, .24)), 3: ((.3, .16, .3), (.74, .21, .16))}, False: {1: ((.55, .3, .3),), 2: ((.55, .3, .25),), 3: ((.55, .33, .2),)}}      # where the folded cloak stands open: u at the hem, half its width in u, how far up; few and wide, or the night is noise
def parted(p, q):
    """0 to 1 across an opening of the folded cloak, None beside it; the second value is how far the next edge is, in u"""
    if p.far: return None
    for at_, w, up in WEDGE[q.side][q.lv]:
        k = (p.v - up) / (1 - up)
        if k <= 0: continue
        h = w * k ** .6 * (1 + 3 * p.open); z = p.u - at_ - .05 * (1 - k)
        if abs(z) < h: return (z + h) / (2 * h)
        if h <= abs(z) < h + .05: return 'edge'
    return None
def cloth(p, q):
    lapel = p.d == 9 and p.u == 0 and p.light == 0 and p.wide == 3
    if lapel: return 'r' if p.c == 'w' else sky(q)(p.sx, p.sy)
    rest = p.open < .3
    if p.d < 1 and (rest or p.inside): return 'r' if p.light < .75 and not p.far else 'w'
    if rest and not (p.wide == 4 and p.panel == 0 and p.d == round(p.d)):
        k = parted(p, q)
        if k is None: return p.c if p.c in 'ABCD' else 'C'
        if k == 'edge': return 'A' if p.u < .5 else 'B'
        q.__dict__.setdefault('night', set()).add((p.x, p.y)); return sky(q)(p.sx, p.sy)
    if p.inside: q.__dict__.setdefault('night', set()).add((p.x, p.y)); return sky(q)(p.sx, p.sy)
    return p.c
def hide(x, y, c, part, q): return 'k' if part == 'finger' and q.coat in ('black', 'violet') and c != 'A' else c
def eye(q):
    if q.coat not in PALE: return head_.EYE
    return dict(E='y' if head_.NOW == 'd' and not q.side else 'p', S='W', V='k')      # purple moons on white are two dark holes
def after(px, q, P):
    """a star that flares throws its light over the edge of its fold"""
    up = lift_(q); q.mass = set(px)
    for x, y, _, f in STARS[q.side]:
        if f is None: continue
        n = flare(q, f); y += up
        if y - up < -21: x, y = round(x * SCALE[q.lv]), round((y - up) * SCALE[q.lv]) + up
        if n > 1 and (x, y) in getattr(q, 'night', ()): px.update({(x + a, y + b): c for (a, b), c in dot(0, 0, 2).items() if (x + a, y + b) in q.night and px.get((x + a, y + b)) != 'k'})
def drop(put, q, at_, x, up, vx, vu, seed=0):
    """a star out in the world: it falls, hops once, lies in the grass, flares and goes out"""
    age = (q.t - at_) % LOOP
    if age > 30: return
    z, h, lies = fly(age, vx, vu, .13, up); hop = 0
    if lies: hop = max(0, .75 * lies - .13 * lies * lies / 2) * .6; z += vx * .4 * min(lies, 11)
    if lies > 20: return
    big = 1 if lies < 12 else 0
    if 12 <= lies < 15: big = 2
    put(dot(0, 0, big), round(x + z), 0, round(h + hop) + (big > 0))
def over(put, q):
    lv = q.lv
    if lv == 1: return
    m = 1 if q.side else -1
    drop(put, q, 84, {2: -15, 3: -20}[lv] if q.side else {2: 13, 3: 17}[lv], {2: 5, 3: 3}[lv], -.8 * m, 1.1)
    if lv > 2: drop(put, q, 12, -10 if q.side else -17, 3, -.5, 1.)
    if lv > 2 and LEAVES <= q.t < 86:
        t = q.t
        if t < LANDS:
            o = {}
            for i in range(48):
                if t - i * .1 < 52: break
                x, y = shot(q, t - i * .1); x, y = round(x), round(y); c = 'WWWWyyyyyybbbbbb'[i // 3]; o.setdefault((x, y), c); i < 27 and o.setdefault((x + 1, y), c)
            x, y = shot(q, t); o.update({(round(x) + a, round(y) + b): c for (a, b), c in dot(0, 0, 2).items()}); up = lift_(q); o = {(x, y): c for (x, y), c in o.items() if (x, y + up) not in q.mass}
            put({(x, y - 4): c for (x, y), c in o.items()}, 0, 4)
        else: x, _ = shot(q, LANDS); a = t - LANDS; put(dot(0, 0, 2 if a < 3 or 12 <= a < 15 else 1 if a < 17 else 0), round(x), 0, 1 + round(max(0, .9 * a - .075 * a * a) * .8)) if a < 21 else None
    x, y = q.P.mouth                                                                                 # his breath throws stars
    for i in range({2: 3, 3: 5}[lv]):
        age = q.t - 52 - i * 3
        if 0 <= age < 24:
            if q.side: vx, vu = (1.5, 1.1, 1.75, 1.3, 1.6)[i], (.9, 1.3, .3, .2, 1.1)[i]; x0, up = x + 4, -y + lift_(q)
            else: vx, vu = (-.8, .85, -.35, .5, -1.1)[i], (.5, .6, .9, .3, .9)[i]; x0, up = x, -y + lift_(q) - 2
            z, h, lies = fly(age, vx, vu, .13, up); lies < 5 and put(dot(0, 0, 2 if age in (6 + i, 7 + i, 8 + i) else 1 if age < 18 else 0), round(x0 + z), 1, round(h) + 1)
def lift_(q): import arms; return arms.lift(q) if q.w else 0
