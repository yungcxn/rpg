"""example.py: what a level set may do, every hook once, plain and ugly on purpose. DRAKE_LOOK=example python3 build.py show_levels
A hook is left out when not needed; none is called for level 1. px are the level's own (F.k: his size, level 3 is 1). Arguments that come again:
lv 2 or 3; i the breath's frame 0 to 7; P the Pose; st P.st, what live() put in me.st: whole numbers, few and small (each new one is drawn anew);
B the parts: B.tube(name, [(out, fwd, up, radius) ..], material, weld), B.ball, B.thorn(name, at, way, long, radius, material), B.skin(name, hub, hem, material, weld),
  B.get(name).pts, B.drop(start of a name), B.shift(start of a name, (out, fwd, up)). his own names: trunk neck tail armL armR legL legR mane0.. claw(L R)0.. skin(L R)0.. spar(L R)0..;
F the places: F.back[0 chest .. 3 rump], F.neckline and F.tailline (rows of out fwd up radius, root to tip), F.head F.mouth F.nape F.hip F.rh F.lh F.rtip F.ltip F.rs F.ls F.heads,
  F.T(p) carries a place of the standing trunk into the pose, F.D(d) a way, F.q 0 seen from front or back, 1 from the side; F.yaw only in paint."""
from scene import *
import skulls
from drake import dims, neckline, wing, unit, claws
FORM = {2: Form(1.5, size=1.05, head=2), 3: Form(2.5, head=3)}      # body: the picked skeleton 1 2 3 or between; size: on top; head: which drawn head
mat('ridge', 'kbyW', .5); mat('ember', 'kwuo', .55); mat('strap', 'kwu', .6, True)     # name, tones dark to light, base (higher: lighter), True: a line where it lies over its own kind
def mass(B, F, lv, i, P):                           # 3d parts, added, moved, gone
    for j, p in enumerate(F.back): B.thorn(f'ridge{j}', p, F.D((0, -.5, 1)), (3 + lv) * F.k, 1.6, 'ridge')
    B.drop('mane')
    a, b = P.st[:2] if P.st else (0, 0)              # a strap that hangs from the neck and swings late
    n = F.neckline[4, :3]; B.tube('strap', [(*n, 1.4), (n[0] + a * .5, n[1] - b * .6, n[2] - 7 * F.k, 1.2), (n[0] + a * 1.6, n[1] - b * 1.8, n[2] - 13 * F.k, .5)], 'strap', 'strap')
    t = F.tailline[-1]; B.ball('club', t[:3] + (0, 0, 1), 2.4 * F.k, 'ridge', 'club')    # another tail end
    if lv == 3:                                      # another neck and head, on the same shoulders, and a small pair of wings
        end = F.head + V(9, -3, 7); way = V(.5, 1, .3); q = neckline(F.T((3, 2, 22)), F.D((.6, .3, 1)), end, way, 22, n=7); B.tube('neck2', [(*p, r) for p, r in zip(q, (3.4, 3.2, 3, 2.8, 2.6, 2.4, 2.2))], 'limb', 'neck2', 3); F.heads.append(Head(end, look=P.look + 14, pitch=P.pitch - 6, jaw=1 - P.jaw, name='second'))
        for s in (-1, 1): root = F.T((s * 3, -6, 17)); B.thorn(f'small{s}', root, F.D((s, -.6, 1)), 11, 1, 'bone', f'small{s}'); tip = root + F.D((s * 8, -5, 8)); B.skin(f'smallskin{s}', root, [tip, root + F.D((s * 6, -9, 1)), root + F.D((s * 1, -7, -4))], 'skin', f'small{s}')
def wing(w, F, lv, st, i):                          # each wing before it is built: w.tips, w.cut, w.skin, w.spar, w.arm (materials, one a panel, or None: none), w.thick, w.open, w.r
    w.holes = {0: ((.5, .7, .14, .12),), 2: ((.4, .6, .1, .15),)}     # panel: ((along the hem 0 1, out from the hand 0 1, half as long, half as wide) ..)
    w.hem = lambda k, t: .10 * (int(t * 9 + k) % 2)  # torn: how much of the way to the hand is gone at t of panel k
    if lv == 3: w.spar = 'ridge'; w.skin = ['ember', None, 'skin']     # one a panel, the last one for the rest
def colour(c, part, m, v, p, lv, st, i, x, y):      # a px of him: c its letter, part and material, v its light 0 to 1, p its place standing (skins: along, out from the hand, panel); x y round his feet -> a letter or None
    return 'n' if part.startswith('leg') and c == 'w' and p[2] < 6 else None
def head(face, view, jaw, lv, st, size):            # face: the drawn head without horns, roles as letters (skulls.py); view front quarter side away back, all look right; -> the head
    if view == 'side': skulls.horn(face, [(3, -3, 1.6), (0, -8, 1.3), (-5, -10, .4)])
    else: [skulls.horn(face, [(s * 4, -2, 1.5), (s * 7, -7, 1.2), (s * 5, -11, .4)], under=True) for s in (-1, 1)]
    return face
def paint(px, F, S, dep, lv, i, P, view):           # px laid on last; S(3d place) -> x, y, nearness; dep[x, y] how near he lies there; F.at[mark] as px
    x, y, near = S(F.back[1]); q = (round(x), round(y) + 2)
    if q in px and near + 6 > dep[q]: px[q] = 'W'
def live(me):                                       # once a frame: me.lag(name, pull aside, pull along): a late swing; me.mind keeps what you like; me.st goes to the hooks
    me.st = me.lag('strap', 0, me.vx * me.f * 2.4)
    if me.c.t % 12 == 0: me.c.rise_('ash', *me.world('back')[:2], 26, 1)
def step(me, i, run): me.c.burst('stone', *me.ahead(8), 1, 2, 1, shape='chip', glow=False, life=10)      # a quarter of a gait gone by: 0 and 2 a wing lands
def blow(me, foe, way, size): me.c.burst('ash', foe.x, foe.y, foe.high, 6, 2, 0 if way > 0 else 180, 90)    # one of his blows lands on foe, way -1 or 1
def under(me, sc): return False                     # before him, on the ground; True: his shadow was drawn here instead
def over(me, sc): pass                              # after him
def PEAK(level):                                    # level 3's own moment, 144 to 240 frames, begins and ends calm in the same place
    c = Stage(); me = Drake(c, 100, 84, level)
    def s(): yield from me.stand(10); yield from me.roar(); yield from me.stand(40)
    return c.film(s(), n=144)
