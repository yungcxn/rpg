# limb_moves.py: his own far arm by its own level, on the frames of arm_moves.py (his name without the figure), looked up by tick, for game.py. the arm is no picture: num gives its joints and limb.py draws
# them; layers uair, air (under, over him): the streaks its five fingers leave in a blow. while it is not in his hand (shoulder, head, drag_in ..) it is the game's (limb.py on_foe, Fall, stand);
# where a move begins with it elsewhere (take, haul, sling_in, hurl) limb.py blend leads in. num:
#   limb <over 0|1> <deg> <side> <open> <x,y,up> ..      the joints from the root, that is mark hand of his own sheet, up under 1 over the grass is 1. alive .16 in limb() while he stands, walks, or it hangs loose
# turn: the whole half round of level 2's sling, 13 frames by where the foe was (right: past our side to the left; down: over the left; up: over the right), he is the frame of turn the arm points to
from game import *
import him_moves as H, arm_moves as M, arm as A, limb as B
from arm import OVER, HOOK, BACK, SLAM, REST
GRIP = {1: (78, 92, 104, 0, .15), 2: (78, 92, 104, 0, .15), 3: (62, 112, 150, 0, .15)}; LOW_ = (14, -8, -34, 0, .2); SKEW = 56; LOOSE = ('run', 'dash', 'land', 'tired')
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'land_end', 'hurt', 'tired', 'take', 'wind', 'light', 'light_end', 'haul', 'down', 'lift', 'down_end', 'sling_in', 'turn', 'sling_end', 'hurl', 'hurl_end')
class Limb(A.Arm):
    aim = False; loose = None; skew = 0; sk = None   # aim: straight where he looks, else as it hangs at rest; skew: raised it stands to the outside, so that seen from the front its way down is a bow
    def azto(s): d = s.me.dir; return {'right': 0, 'left': 180, 'down': 92 - s.skew if s.aim else 128, 'up': -88 - .55 * s.skew if s.aim else -42}[d]
    def root(s): x, y, u = s.me.world(s.me.hand(0)); return x, y + .5, u
    def lay(s): s.pts = B.lay(s.level, s.root(), s.az, s.ang)
    def tick(s):
        m = s.me; s.flash = 0; s.y = m.y
        if s.loose:
            push = 0 if m.side_ == 'right' or abs(m.vy) < .5 else B.ASIDE * (-1 if m.side_ == 'down' else 1)
            for _ in range(2): s.loose.tick(s.level, s.root(), aside=push)
            s.pts = s.loose.P; want, side = B.pointed(s.pts, 0, 0); s.hdeg = B.eased(B.eased(s.hdeg, want), want); s.side = 1 if math.cos(math.radians(s.hdeg)) >= -.05 else -1; s.open += (.35 - s.open) * .3; return
        for sub in range(3):
            if s.tw: a, b, n, how, i = s.tw; i += 1 / 3; q = EASE[how](min(1, i / n)); s.pose = tuple(lerp(u, v, q) for u, v in zip(a, b)); s.tw = (a, b, n, how, i) if i < n - .01 else None
            live = 2.2 * math.sin((m.c.t + m.t0) * math.tau / H.SWAY) if s.calm else 0; lag = -(m.vx if m.side_ == 'right' else abs(m.vy)) * 4 if s.calm else 0
            for i, f in enumerate(s.f_()): w = s.pose_at(f) + (live + lag) * f; k = (.62 - .26 * f) if s.fast else .2; most = 40 if s.fast else 9; s.ang[i] += max(-most, min(most, (w - s.ang[i]) * k))
            s.wr += (s.pose[3] - s.wr) * .3; s.open += ((s.hopen if s.hopen is not None else s.pose[4]) - s.open) * .32
            if s.sk: n, i = s.sk; i += 1 / 3; s.skew = SKEW * (1 - min(1, i / n) ** 1.4); s.sk = (n, i) if i < n - .01 else None; s.az = s.azto()      # it swings in as it comes down
            elif s.spin is not None: s.az = s.spin
            else: d = A.wrap(s.azto() - s.az); w = 7 if s.fast else 14 if s.level == 1 else 7; s.az += max(-w, min(w, d * .3))
            s.lay()
            if s.blend > 0 and s.old: s.pts = B.blend(s.old, s.pts, 1 - s.blend / 7); s.blend -= 1 / 3
            want, side = B.pointed(s.pts, s.wr, s.az); d = A.wrap(want - s.hdeg); s.hdeg += d if s.fast else max(-14, min(14, d * .4)); s.side = 1 if math.cos(math.radians(s.hdeg)) >= -.05 else -1
            if s.smearing > 0: s.smearing -= 1 / 3; s.hist.append((s.screen(s.pts[-1]), s.tip(), s.screen(s.pts[len(s.pts) // 2]), s.c.t + sub / 3))
        s.hist = [h for h in s.hist if s.c.t - h[3] < 4.6]
    def across(s, h):                                # what draws the streak: along the hand; from the front and behind it comes at us or goes away, so there across it, finger beside finger, thin at its tail
        (a, b), (x, y), _, t = h; x, y = lerp(a, x, .7), lerp(b, y, .7); w = (4.5, 6, 7.5)[s.level - 1] * max(.12, 1 - (s.c.t + 1 - t) / 4.8) ** .8; return (x - w, y), (x + w * .8, y), (x - w, y), t
    def over(s): return s.pts[-1][1] >= s.pts[0][1] - 1.5
    def draw(s, sc):
        if s.hist: over = s.over(); sc.who = 'air' if over else 'uair'; ahead = s.me.side_ != 'right' or s.spin is not None; keep = s.hist; s.hist = [s.across(h) for h in keep] if ahead and s.spin is None else keep; s.streak(sc, round(s.me.x), round(s.me.y) + 90 * ahead, 1.4 if over else -1.2); s.hist = keep; sc.who = s
    def snap(s, pose): s.pose = pose; s.ang = [A.l3(pose, q) for q in s.f_()]; s.az = s.azto(); s.wr, s.open = pose[3:]; s.lay(); s.hdeg, s.side = B.pointed(s.pts, s.wr, s.az)
    def held(s): s.loose = None; s.old = s.pts[:]; s.blend = 7; s.mode = 'held'
class Bearer(M.Armer):
    """him, unseen, with the arm in his hand; body level 2 carries it, the joints are told from the hand"""
    def __init__(s, c, x, y, level, f): super().__init__(c, x, y, 2, f); s.L = level; s.hidden = True; m, s.level = s.level, level; s.limb = Limb(c, s); s.level = m
def part(r, me): return r.who if r.who in ('air', 'uair') else None
def num(me, R, off):
    a = me.limb; X, Y, U = a.pts[0]; J = ' '.join(f'{x - X:.2f},{y - Y:.2f},{u - U:.2f}' for x, y, u in a.pts); return [f"limb {int(a.over())} {a.hdeg:.1f} {a.side} {max(0, a.open):.2f} {J}"]
# what the arm does while he does his: beside his script, from the same first frame
def ways(me, base):
    a = me.limb; L = a.level
    def to(pose, n, how='both', smear=False, fast=True): a.to(pose, n, how, smear, None, fast)
    if base == 'wind': a.aim = True; a.skew = SKEW; to(HOOK, 4)
    if base == 'light': a.aim = True; a.skew = SKEW; to(BACK, 3); yield from wait(3); a.sk = (4, 0); to(SLAM, 3, 'into', True)
    if base == 'light_end' or base == 'down_end' or base == 'sling_end' or base == 'hurl_end': a.aim = False; a.rest(6 if base != 'hurl_end' else 9)
    if base == 'take': yield from wait(3); a.held(); a.rest(4)
    if base == 'haul': a.aim = True; yield from wait(5); a.skew = SKEW; to(GRIP[L], 7, 'out', True)
    if base == 'down': a.aim = True; a.hopen = .15; a.skew = SKEW; yield from wait(3); a.sk = (5, 0); to(LOW_, 4, 'into', True)
    if base == 'lift': a.aim = True; a.hopen = .15; a.skew = SKEW; to(GRIP[L], 7, 'out', True)
    if base == 'sling_in': a.aim = True
    if base == 'hurl': a.aim = True; a.hopen = .2; yield from wait(7); a.skew = -SKEW * .6; to((130, 156, 186, 0, .2), 8, 'into', True)
    if base == 'land_end': a.held(); a.rest(6)
    yield
START = dict(wind=REST, light=HOOK, light_end=SLAM, haul=(20, 0, -20, 0, .2), lift=LOW_, down_end=LOW_, sling_in=(8, 0, -6, 0, .2), sling_end=(8, 0, -6, 0, .2), hurl=(30, 10, -10, 0, .2))
def begin(me, base, f):
    a = me.limb; L = a.level; a.aim = base in ('light', 'light_end', 'haul', 'down', 'lift', 'down_end', 'sling_in', 'sling_end', 'hurl', 'hurl_end'); a.skew = SKEW if base in ('light', 'down') else 0
    if base in ('hurl_end',): a.snap((50, 24, -6, 0, .2))
    elif base == 'down': a.snap(GRIP[L])
    elif base in START: a.snap(START[base] if base != 'wind' else REST[L])
    else: a.snap(REST[L])
    a.fast = base in ('light', 'down', 'lift'); a.calm = base in ('idle', 'walk', 'hurt'); a.smearing = 0
    if base in ('light_end', 'down_end', 'hurl_end') : a.fast = False
    if base in LOOSE:
        a.loose = B.Fall(B.lay(L, a.root(), {'right': 180, 'down': -60, 'up': 120}[f] if base == 'run' else a.azto(), (0, -10, -20) if base == 'run' else REST[L]))
        if base == 'tired': [a.loose.tick(L, a.root()) for _ in range(160)]
    if base == 'land_end': a.pts = list(LANDED[L, f])
    if base == 'take': x, y, u = a.root(); a.pts = B.stand(L, me.x + 10 * (f == 'right') - 7 * (f == 'down') + 7 * (f == 'up'), me.y + 1 + 5 * (f == 'down') - 4 * (f == 'up'), {'right': 180, 'down': -52, 'up': 138}[f], 0); a.loose = B.Fall(a.pts)
LANDED = {}
def lying(level, f):                                 # where the lurch leaves it
    if (level, f) not in LANDED: moves('land', f, level)
def moves(name, f, level):
    base = name
    if base in ('sling_in', 'turn', 'sling_end') and level != 2 or base in ('hurl', 'hurl_end') and level != 3 or base == 'lift' and level != 3: return []
    if base == 'land_end': lying(level, f)
    class Me(Bearer):
        def __init__(s, *q):
            super().__init__(*q)
            if base not in M.SCRIPT and base != 'hurt': begin(s, base, f)
    k = 1 if level == 1 else 2; his = {'idle': f'idle{k}', 'walk': f'walk{k}'}.get(base, base)
    if base == 'turn': return turned_by(f, level)
    if base in ('dash', 'land'):
        def lurch(me):
            for _ in M.lurch(me): yield; LANDED[level, f] = [tuple(q) for q in me.limb.pts] if me.c.t < 41 else LANDED[level, f]
        fr = film(Me, lurch, level, f, part, lambda me: {}, num=num)[:-6]; fr[H.DROP - 1].hit = 'lands'; return fr[:H.DROP] if base == 'dash' else fr[H.DROP:]
    if base in ('idle', 'walk', 'run', 'tired'): return M.moves(his, f, level, Me, k, part, num, lambda me: {}, 6 if base != 'tired' else 1)
    if base == 'hurt':
        def script(me): me.struck(-1 if f != 'down' else 1); yield from me.stand(12)
    else:
        def script(me): yield from side_by(M.SCRIPT[base][1](me), ways(me, base))
    n = [0]
    def make(c, x, y, l, f): me = Me(c, x, y, l, f); M.begun(me, base); begin(me, base, f); me.t0 = 1 - n[0] if base in M.ENDS else 0; return me
    Me.k = k
    if base in M.ENDS: n[0] = film(make, script, level, f, count=True)
    fr = film(make, script, level, f, part, lambda me: {}, num=num)
    if base in M.HIT: i, w = M.HIT[base]; fr[i].hit = w
    return fr
def side_by(a, b):
    for _ in a: next(b, None); yield
def turned_by(f, level):
    a0 = {'right': 0, 'down': 90, 'up': -90}[f]
    def make(c, x, y, l, f): me = Bearer(c, x, y, l, f); me.limb.snap((8, 0, -6, 0, .2)); me.limb.spin = a0; me.limb.ang = [0.0] * me.limb.n; return me
    def g(me):
        a = me.limb; a.fast = True; me.lock = False; me.calm = False
        for i in range(13): az = a0 + 180 * EASE['both']((i + 1) / 13); a.spin = az; me._dir = {0: 'right', 1: 'down', 2: 'left', 3: 'up'}[round(az % 360 / 90) % 4]; me.p = M.turn_pose(me, int(i % 6 >= 3)); a.smearing = 2; yield
    return film(make, g, level, f, part, lambda me: {}, num=num, go=False)
