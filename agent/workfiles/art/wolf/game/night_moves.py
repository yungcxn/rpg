# night_moves.py: Nightfall's moves for game.py (night.py b), his own scripts on a stage nobody draws. layers beside body and smear:
# night: where the day has a hole in his arms (levels 2, 3): the game shows the stars of the place there (night.py sky), they do not go along with him;
# dark: him in his own night, black but for eyes and claws. by night the game plays the blows a quarter quicker, the pictures are the same
from game import *
import night as N, base_moves as base
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', 'light1', 'light1_end', 'light2', 'light2_end', 'light3', 'light3_end', 'drag', 'tap', 'gather', 'gather1', 'gather2', 'gather3', 'throw1', 'throw2', 'throw3')
GROWS = 5                                            # px his talons get longer a stage
class Nox(N.Nox):
    floor = property(lambda s: 39 if s.dir == 'down' else 5)
    def ribbons(s, h, *a, **k): return along_blow(s, h, 9, super().ribbons)
    def both(s, h, T, i):                            # both paws at once, from the front or behind: the way of his own talons, three streaks a paw, thick at the claw, a thin tail outside where it came from
        T = [q for q in T if T[-1][6] - q[6] < 5]; late = s.c.t - T[-1][6]; l = s.level
        if late > 5: return {}
        P_ = [(q[0] + q[i][0] - s.x, q[1] - s.y + q[i][1] - q[2] + s.lift) for q in T]; side = 1 if P_[-1][0] > 0 else -1; rise = P_[-1][1] < P_[0][1]; back = s.dir == 'up'
        ux, uy = (side * .8, -.6) if rise else (-side * .55, -.84) if back else (-side * .3, .95); R = ((8, 11, 15) if rise else (26, 32, 37) if back else (9, 12, 16))[l - 1] + s.more * .4      # the talons reach on the way the blow goes
        way = [(lerp(a[0], b[0], j / 24), lerp(a[1], b[1], j / 24)) for a, b in zip(P_, P_[1:]) for j in range(24)]; n = len(way); eat = late * (.28 if back and not rise else .19); ins, hot = {}, set(); whole = min(1, sum(math.dist(a, b) for a, b in zip(P_, P_[1:])) / 22)
        for z, (a, b) in enumerate(way):
            k = (z + 1) / n; g = (k - eat) / max(.01, 1 - eat)
            if g <= 0 or eat >= 1: continue
            if not rise: b = max(b, -10 if back else -24)                     # it comes in from the sides: straight from above it is a pair of ears
            wide = side * ((13, 16, 19)[l - 1] * (1 - k) ** 1.3 if not rise else (8, 10, 12)[l - 1] * math.sin(math.pi * k) - (17, 21, 25)[l - 1] * (1 - k) ** 1.6) * whole      # an uppercut starts crossed on the ground before him: the middle is raked
            b += (6 + 3 * l) * (1 - k) if rise and not back else 0
            for j in (0, 1, 2):
                r = (.8, 1.2, 1.7)[l - 1] * s.sw * (.85, 1.1, .9)[j] * g ** .8 * (1 - late * .1) * (.6 + .4 * whole); born = (.18, .06, .28)[j] + .12 * N.noise2(late, j, 4)      # each begins at another place: no gaps, they left dots
                if g < born: continue
                m = R * (.8, 1, .72)[j] * k ** 1.2; o = (j - 1) * (4.2, 4.6, 5.8)[l - 1] * (.45 + .55 * k); x0, y0 = a + ux * m - uy * o + wide, b + uy * m + ux * o
                for x in range(math.floor(x0 - r), math.ceil(x0 + r) + 1):
                    for y in range(math.floor(y0 - r), math.ceil(y0 + r) + 1):
                        if math.hypot(x - x0, y - y0) <= max(.6, r): ins[x, y] = max(g, ins.get((x, y), 0)); g > (.8, .72, .6)[l - 1] and late < 2 and (x - x0) * side > -.1 * r and hot.add((x, y))
        t = s.c.t; X, Y = s.x, s.y - s.lift; px = {q: ('e' if l == 1 else 'W') if q in hot else 'k' if l == 3 else N.sky(q[0] + X, q[1] + Y, t, l) for q in ins}
        if l == 3: px.update({(x - side, y): 'b' for x, y in ins if (x - side, y) not in ins and N.noise2(x // 3, y // 3, 6) > .3})
        elif l == 2: px.update(N.rimmed(ins, l, t))      # level 1 without: its three ran into one band
        return {q: v for q, v in px.items() if q[1] <= s.floor + s.lift}
CL = ((1, 'k', 0),) * 2
def kit(me): return 'night', round(me.more)
def wear(level, more, f, pose): m = types.SimpleNamespace(level=level, more=more, long=N.REACH[level], bare=False, dir=f, p=pose); return (lambda B, F: N.arms_(B, F, m)), (lambda px, F, S, dep: N.talons_(px, F, S, dep, m))
import types
def finish(px, k, f, level, at):                     # night.sky_ without its stars, and where it asked for the sky
    hole = {}; sky, star = N.sky, N.star; m = types.SimpleNamespace(level=level, coat=COAT or level, c=types.SimpleNamespace(t=k.t), x=0, y=k.lift, lift=k.lift, last=px, dark=0, at=at.__getitem__); L = {}
    def asked(x, y, *a): hole[round(x), round(y)] = 'W'; return sky(x, y, *a)
    N.star = lambda *a: None; N.sky = asked
    try:
        L[''] = {**px, **N.sky_(m)}; L['night'] = {q: c for q, c in hole.items() if q in px}; m.dark = 1; L['dark'] = {**px, **N.sky_(m)}
    finally: N.sky, N.star = sky, star
    return L
WEAR['night'], FINISH['night'] = wear, finish
def film(level, script, f): return filmed(Nox, level, script, f, kit)
def then(pose, n, how='both'):                       # out of a blow's last pose back into his stand
    def s(me): me.p = pose; yield from me.play(Key(me.rest, n, 0, how, lift=0)); me.calm = True
    return s
GO = dict(go=(-3, 9, 1))                             # rake_dark
def tap(me): yield from me.play(Key(N.UPT, 7, -16, 'both')); yield from me.play(Key(N.DNS, 2, 1, 'line'), Key(N.DNT, 3), Key(N.LOWR, 9)); yield from me.settle(5)
def gather(me): yield from me.play(Key(N.ARMS, 6, -2, 'both'))
def stage(n):                                        # roll_up: nine frames the dark comes in and his talons grow, then he holds it, shaking
    def s(me):
        me.p = N.ARMS; me.calm = False
        for q in range(9): me.more = min((n - 1) * GROWS + (q + 1) / 9 * GROWS, 11 if me.level == 3 and me.dir != "right" else 99); yield      # arms spread towards us: the store takes 80 px
    return s
def throw(n):
    def s(me): me.p = N.ARMS; me.more = n * GROWS; me.sw = 1.15; yield from N.down_(me, n=(3, 2, 8), go=(0, 9, 2)); me.more = 0; me.sw = 1; yield from me.settle(7)
    return s
SCRIPT = dict(light1=lambda me: N.r1(me, **GO), light2=lambda me: N.r2(me, **GO), light3=lambda me: N.r3(me, go=(-2, 9, 0)), light1_end=then(N.R1T, 4), light2_end=then(N.R2T, 4), light3_end=then(N.UPT, 4), tap=tap, gather=gather, **{f'gather{n}': stage(n) for n in (1, 2, 3)}, **{f'throw{n}': throw(n) for n in (1, 2, 3)})
HIT = dict(light1=6, light2=6, light3=6, tap=10, throw1=4, throw2=4, throw3=4)
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    if name[-1] in '23' and name[:-1] in ('gather', 'throw') and int(name[-1]) > level: return []      # a stage a level
    if name == 'idle': return film(level, lambda me: (me.mind.update(w=24), me.stand({1: 48, 2: 144, 3: 48}[level]))[1], f)
    if name in SCRIPT:
        fr = film(level, SCRIPT[name], f)
        if name in HIT: fr[HIT[name]].hit = name
        return fr
    if name in ('walk', 'run', 'tired', 'drag'):
        fr = [copy.copy(k) for k in base.moves('run' if name == 'drag' else name, f, level)]
        for i, k in enumerate(fr):
            k.cl, k.kit, k.t = CL, ('night', 0), i * k.ticks // 2
            if name == 'drag': k.pose = Pose(k.pose); k.pose.jaw = .8
        return fr
    return film(level, base.script(name, f), f)
def prove():                                         # frame for frame the poses of the picked clips' own scripts
    def poses(fr): return [((*k.pose.key()[:-1],), k.lift, round(k.go, 2), k.kit) for k in fr]
    for l in (1, 2, 3):
        for a, b in (((lambda me: N.b_tap(types.SimpleNamespace(me=me, c=types.SimpleNamespace(go=lambda g: None), B=[], box=lambda: (0, 1, 0, 1)))), ('tap',)), ((lambda me: rolled(me, l)), ('gather', *(f'gather{i + 1}' for i in range(l)), f'throw{l}'))):
            p, q = poses(film(l, a, 'right')), [x for n in b for x in poses(moves(n, 'right', l))]; print(l, b[0], 'same' if p == q else f'DIFFERS {len(p)} {len(q)} at {next((i for i, (x, y) in enumerate(zip(p, q)) if x != y), "the end")}')
def rolled(me, l): D = N.Dark(me.c, me); return N.roll_up(D, l, 0)
