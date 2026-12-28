# gate_along.py: the hedge of dead arms (morph_crew.py aside) across a passage one walks left to right: the roots stand at the
# upper and the lower thicket, the upper arms hang down into the way, the lower ones reach up into it
from morph_crew import *
from morph_crew import _dim
LANE, HX, LAST = 62, 92, 176                                   # where one walks, where the hedge stands
ROOTS_ = ((-1, -13, 41, 1, 5, -17, -70, -1), (-1, 0, 38, 0, -4, -15, -110, 1), (-1, 12, 42, 2, -7, -16, -130, 1), (-1, -8, 43, 0, 9, -10, -30, -1), (-1, 6, 44, 1, 3, -13, -80, 1), (-1, 15, 43, 0, -9, -8, -165, 1),
          (1, -14, 67, 2, 8, -19, -60, -1), (1, 1, 68, 0, -6, -20, -115, 1), (1, 13, 67, 1, -4, -21, -95, 1), (1, -8, 77, 1, 3, -20, -85, -1), (1, 6, 79, 2, 7, -17, -55, -1), (1, 15, 80, 0, -10, -14, -140, 1))      # thicket above or below, x, y, sleeve, the wrist from the root, the hand, the elbow
def corridor(g):                                    # the two masses above and below the way, their shade on the lawn
    p = g.load(); B = bush(); spots = [(x + (r % 2) * 14 - 20, y) for r, y in enumerate((-24, -8)) for x in range(0, 200, 38)] + [(x + (r % 2) * 14 - 20, y) for r, y in enumerate((78, 92)) for x in range(0, 200, 38)]; m = Image.new('L', g.size, 0); [m.paste(255, (x, y), B.getchannel('A')) for x, y in spots]; q = m.load()
    for x in range(g.width):
        for y in range(g.height):
            if any(0 <= x - i and 0 <= y - i // 2 and q[x - i, y - i // 2] for i in range(1, 9)): p[x, y] = stage.RGB['g']
    [g.paste(B, s, B) for s in spots]
class Walker(Goer):
    def walk(s, him, x1, v):
        n = 0
        while x1 - s.x > v: s.x += v; n += 1; s.pic = sprites()['walk', 'right', int(n / 2.5) % 8] if him else men()['move', 'right', int(n * v / 2.6) % 6]; yield
        s.x = x1; s.pic = sprites()['idle', 'right', 0] if him else men()['idle', 'right', 0]
def _along(level):
    cuts = []; c = Stage(176, 100, seed=5); corridor(c.sc.ground); me = Walker(c, 40, LANE, 'tricorn', 2); M = men(); arms_ = []
    for i, (q, dx, y, kind, *_r) in enumerate(ROOTS_): a = Limb(c, HX + dx, y, kind, 1 if dx < 0 else -1); a.q, a.i = q, i; arms_.append(a)
    def shut(a, snap=False): _, _, _, _, wx, wy, h, b = ROOTS_[a.i]; a.to(wx, wy, h, .12, 0, b, snap=snap); a.grope = .3; a.sway = 1.6; a.shiver = 0; a.z = 0; a.rate, a.damp = .3, .6
    def aim(a, x, h, ang, curl): a.to(x - a.x, me.y - a.y - h, ang, curl, 0, 1 if a.q < 0 else -1)
    [shut(a, True) for a in arms_]; grab = arms_[3], arms_[6], arms_[9]; HOLD = ((7, 13, 160), (6, 7, 180), (3, 3, 215))
    def wake():
        for a in arms_: a.sway = .5; a.to(a.want[0] - 5, a.want[1] - 4, a.want[2], 0, 0, a.want[5]); a.rate, a.damp, a.grope = .35, .6, 0
    def play():
        me.man = None; me.pic = M['idle', 'right', 0]; yield from wait(6); yield from me.walk(False, 70, 1.3); wake(); yield from wait(4)
        for a in arms_: a.rate, a.damp = .6, .62; a.to(-13 - a.i % 3 * 2, -(8, 13, 10, 5)[a.i % 4], (165, 190, 175, 150)[a.i % 4], .3, 0, 1)
        for a, (x, h, ang) in zip(grab, HOLD): a.z = 24; aim(a, me.x + x, h, ang, .2)
        yield from wait(2); me.pic = M['hurt', 'right', 0]; [setattr(a, 'at', a.want[:]) for a in grab]
        for i in range(5): me.x = 72 + (1, -1)[i % 2] * 1.4; me.lift = min(5, i * 1.6); [aim(a, me.x + x, h + me.lift, ang, .9) for a, (x, h, ang) in zip(grab, HOLD)]; yield
        for a in grab: a.to(-19, -8 if a.q < 0 else -16, 185, 0, 0, 1); a.z = 0
        for i in range(9): k = (i + 1) / 9; me.x = lerp(72, 40, k); me.lift = 5 + 12 * math.sin(k * math.pi * .9) - 5 * k; yield
        me.lift = 0; turf(c, me.x, me.y, 13, 9); c.jolt = 3; [shut(a) for a in arms_]
        for q in (M['lift', 'right', 0],) * 6 + (M['hurt', 'right', 0],) * 2: me.pic = q; yield
        me.pic = M['idle', 'right', 0]; yield from wait(3)
        cuts.append(c.t); c.bits.clear(); me.pic = sprites()['idle', 'right', 0]; me.x = 40; [shut(a, True) for a in arms_]; yield from wait(2); yield from me.walk(True, 68, 1.3); wake(); yield from wait(4)
        for a in arms_: a.rate, a.damp = .6, .62; a.to(-12 - a.i % 3 * 2, -(12, 16, 10, 14)[a.i % 4], (165, 200, 180, 150)[a.i % 4], .3, 0, 1)
        feel = arms_[3], arms_[6]; at = (6, 3), (5, 0)
        for a, (x, h) in zip(feel, at): a.z = 24; aim(a, me.x + x, h, 175, .2); a.damp = .48
        yield from wait(3)
        for i in range(9): [aim(a, me.x + x + (0, 1, 2, 2, 1, 1, 0, 1, 1)[i], h + (0, 0, 1, 1, 0, 0, 0, 1, 0)[i], 175, (.8, .8, .2, .2, .9, .9, .2, .9, .9)[i]) for a, (x, h) in zip(feel, at)]; yield
        for a in arms_: a.sway = 0; a.rate, a.damp = .6, .6; s_ = 1 if ROOTS_[a.i][1] > 0 else -1; a.to(s_ * (4 + a.i % 3), -(15, 17, 13, 16, 14, 15, 17, 13, 16, 14, 15, 12)[a.i], 90 - s_ * 15, .35, 0, s_); a.shiver = 1
        for i in range(7):
            if i == 5: [setattr(a, 'shiver', 0) for a in arms_]
            if i > 2: [setattr(a, 'z', 0) for a in arms_]
            yield
        c.go(salutes()); yield from wait(9)
        for n in range(3): [(aside(a), setattr(a, 'rate', .16), setattr(a, 'damp', .74)) for a in arms_ if (2, 1, 0, 0, 1, 2, 0, 1, 0, 2, 1, 2)[a.i] == n]; yield from wait(2)
        c.go(closes()); yield from me.walk(True, 136, 1.7)
    def aside(a):                                    # laid along the thicket's foot, out of the way: the upper back to the leaves, the lower flat on the turf
        s_ = 1 if ROOTS_[a.i][1] > 0 else -1
        if a.q < 0: a.to(s_ * (20, 21, 20, 21, 21, 20)[a.i], -(4, 3, 5, 2, 4, 3)[a.i], (0 if s_ > 0 else 180), .3, 0, -s_)
        else: a.to(s_ * (18, 17, 20, 19, 17, 19)[a.i - 6], (3, 5, 4, 1, 0, 1)[a.i - 6], 15 if s_ > 0 else 165, .3, 0, -s_)
    def closes():
        yield from wait(22); late, pal = arms_[8], arms_[7]
        for n in range(3): [shut(a) for a in arms_ if (0, 1, 2, 1, 0, 1, 2, 1, 2, 0, 1, 2)[a.i] == n and a not in (late, pal)]; yield from wait(3)
        late.to(3, -20, -100, .1, 0, 1); late.rate = .3; shut(pal); yield from wait(8); shut(late)
    S = Mate(c, 44, 82, 1, 1); hole = pit(c, 44, 82, 9)
    def salutes():
        yield from risen(c, S, hole, 6, .72); yield
        S.p = SALUTE; S.hail = True; c.burst('bone', S.x + 5 * S.f, S.y + 1, 9, 4, 1.3, lift=1, life=9); yield from wait(34); yield from sunk(c, S, hole, 7)
    def again(): yield from wait(LAST - 5); cuts.append(c.t); [shut(a, True) for a in arms_]; c.bits.clear(); S.hidden = True; hole.k = 0; me.x = 40; me.pic = M['idle', 'right', 0]; yield
    fr = c.film(play(), again(), n=LAST); dark = {stage.RGB[a]: stage.RGB[stage.NIGHT[a]] for a in stage.NIGHT if a != '.'}
    for t in cuts:
        for i, n in ((t - 2, 1), (t - 1, 3), (t, 3), (t + 1, 1)):
            for _ in range(n): fr[i] = _dim(fr[i], dark)
    return fr
SCENES = dict(along=_along); LEVELS = dict(along=(2,))
