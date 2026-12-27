# weights_man.py: the man who trains in weights: the loads (laced sack, iron collar, half a millstone) as small solids lit from the upper left,
# his body on long straight legs, his stance (both arms on one slanted line, a load under each end), the poses S
from scene import *
import man as kit
IRON = ('...yp...\n...pn...\nyp.nn.yp\nppnpnnpn\npnnppkpn\npnnWpkpn\npnnpnkpn\npnkkkkpn\nnk.pn.nk\n...pn...\n..yppn..\n..pnnk..', '.yppppnn.\n.pnnnnnk.\nypnpWpknyp\npnnnpnkkpn\n.yppppnn.\n.pnnnnnk.')      # two rims, blunt studs, a foot of iron on its heavy side
def slung(text, hang, top):                         # a small drawing turned so that its foot points to hang; the arm runs through its row top
    R = text.split(); a = math.radians(hang - 90); out = {}; ca, sa = math.cos(a), math.sin(a); w = len(R[0])
    for x in range(-14, 15):
        for y in range(-14, 15):
            u, v = math.floor(x * ca + y * sa + w / 2 + .01), math.floor(-x * sa + y * ca + top + .01)
            if 0 <= v < len(R) and 0 <= u < w and R[v][u] != '.': out[x, y] = R[v][u]
    return out
def cuff(ang, long=5.6, side=None):                 # a flat bag of dull cloth laced round a forearm or shin, its sand sunk to the lower end and the lower side; one crossed lace down the outer side. side: where it sags on an upright limb
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); flip = 1 if u > .25 or (abs(u) <= .25 and (side or 180) == 180) else -1; out = {}
    for x in range(-14, 15):
        for y in range(-12, 13):
            p, q = x * u + y * v, (-x * v + y * u) * flip; e = p / long * (1 if v >= 0 else -1)
            if abs(e) > 1: continue
            full = abs(v) * e * 1.1; hi, lo = 2.4 + full * .6 + .5 * (e > .8), 3 + full + .9 * abs(u) * (abs(e) < .6) + .5 * (e > .8)
            if -hi <= q <= lo: out[x, y] = 'w' if q > lo - 1.6 or e > .84 else 'u'
    Z = ((-.74, -1), (-.4, 1.2), (-.12, -.9), (.2, 1.4), (.44, -.6), (.74, .9))      # the lace: one line to and fro down the outer side, never even
    for (e0, q0), (e1, q1) in zip(Z, Z[1:]):
        for i in range(7):
            j, q = lerp(e0, e1, i / 6) * long, lerp(q0, q1, i / 6) * flip; k = round(j * u - q * v), round(j * v + q * u)
            if k in out: out[k] = 'k'
    edge = sorted((p for p in out if out[p] == 'u' and (p[0], p[1] - 1) not in out), key=lambda p: p[0] * .7 + p[1]); out.update({p: 's' for p in edge[:3]}); return out
BAG = """
.........suuuu....
......ssuuuuuuuu..
u.uuuuuuukuuuuuuw.
uukuuukukukuukuuuw
ukukukuukuukukukww
kuuukuuuuuuukuuuww
uuuuuuuuwwwwwwwwww
wwwwwwwwwwwwwwwwww
""", """
.......suuu...
....ssuuuuuuw.
u.uuuuukuuuuuw
uukukukukukuuw
ukukkuuukukuww
kuuuuuwwwwwwww
wwwwwwwwwwwwww
"""      # slumped: its sand gone to one end, the other flat cloth cut square, the lace to and fro over it
FLAT = """
.oo................
.uuo...............
.wuuoooo...oooooo..
..wuuuuuooouuuuuuo.
..wwswwuuuuuuswwwu.
..uuwwwsswwsswwuuuw
..uuuuuwwwwwwuuuuuw
..wuuuuuuuuuuuuuuww
..wwwwwwwwwwwwwwww.
""", """
.oo...........
.wuo.ooo.oooo.
..wuuuuuouuuuo
..wsswuuusswwu
..uuwwsswwwuuw
..uuuuuuuuuuuw
..wwwwwwwwwwww
"""      # it lies flat, its sand run out: laced crosswise, square, one corner turned up
SAND = {(8, 0): 's', (9, 0): 's', (7, 1): 's', (8, 1): 's', (9, 1): 's', (10, 1): 's', (11, 1): 's', (5, 2): 'o', (6, 2): 's', (7, 2): 's', (8, 2): 's', (9, 2): 's', (10, 2): 's', (11, 2): 's', (12, 2): 'o', (7, 3): 'o', (9, 3): 'o', (10, 3): 'o'}
LUMP = """
.yyp....ypn.
yppnyyypppnn
yppWppppppnn
yppnppppppnn
kkkkkkkknpnn
pppnnnnnnpnn
pppnnnnnWpnn
ppnnnnnnnnnn
.pn.....nnn.
""", """
.yp....yn.
yppyyypppn
yppWppppnn
kkkkkknpnn
pppnnnWpnn
ppnnnnnnnn
.pn....nn.
"""      # the iron shut: a lump, two rims and the band between them, two rivets, the seam
COLLAR = """
......yyyypp........
....yyppppppppn.....
...yppnnnnnnnpppn...
..yppnn......nnppn..
..ppn..........npWn.
.bbbp..........nppn.
bbbnpp.........nppn.
bbnnpWpyyy....yyppn.
.nnnpppppy....yppnn.
..nnnppWpp....ppnn..
....nnnnpp....pnn...
......nnnn....nn....
""", """
.....yyypp.....
...yyppppppn...
..yppnnnnnppn..
..pnn.....npWn.
.bbp......nppn.
bbbnpp....nppn.
bbnnpWyy..yppn.
.nnnpppy..ppn..
...nnnpp..pn...
.....nnn..n....
"""      # the iron on the grass, seen from above as the land is: two thick half rings on a hinge knob, cut square, open by a hand
def turned(text, ang, cut=False):                   # a small drawing turned about its middle; cut: only what is told
    R = text.split(); H, W = len(R), max(map(len, R)); a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); out = {}
    for x in range(-12, 13):
        for y in range(-12, 13):
            u, v = math.floor(x * ca + y * sa + W / 2 + .01), math.floor(-x * sa + y * ca + H / 2 + .01)
            if 0 <= v < H and 0 <= u < len(R[v]) and R[v][u] != '.': out[x, y] = R[v][u]
    return out
STONE = ('...######....\n.#########...\n###k###k####.\n##k###k###k##\n#k###k###k###\n#############\ngg######.###.'.split(), '...####...\n.#######..\n##k##k###.\n#k##k##k##\n#######k##\ng####.###.'.split())      # k: the furrows
def half(ang, hang, small=False):                   # half a millstone: its broken straight side to the limb, the round side to hang; one flat dressed face with three straight furrows, a corner gone, a little moss. lit from the upper left however it hangs
    a, h = math.radians(ang), math.radians(hang); u, v = math.cos(a), math.sin(a); s = 1 if -v * math.cos(h) + u * math.sin(h) >= 0 else -1; T = STONE[small]; H, W = len(T), len(T[0]); px = {}
    for x in range(-11, 12):
        for y in range(-11, 12):
            p, q = math.floor((x * u + y * v) * (1 if v < .5 else -1) + W / 2 + .01), math.floor(H / 2 - (-x * v + y * u) * s + .01)
            if 0 <= p < W and 0 <= q < H and T[q][p] != '.': px[x, y] = T[q][p]
    for (x, y), c in list(px.items()):
        l = x * .75 + y + (soft(x * 1.4 + 5, y * 1.4, 7) - .5) * 5; f = c == 'k'
        if c != 'g': px[x, y] = ('b' if l < -2 else 'k') if f else 'W' if l < -6 and (x, y - 1) not in px else 'y' if l < -1 else 'b' if l < .6 else 'n'
    return px
def solid(level, ang, hang=None, small=False):      # a load round the point where the arm runs through it. ang: the way of the arm (0 ahead, 90 down); hang: where its heavy side points (None: across the arm, down)
    if level == 1: return ink(cuff(ang, 4.8 if small else 5.6, hang))
    if level == 2 and small: return ink(stamp(IRON[1], (0, 0), 0 if abs(ang - 90) < 40 else ang - 90))
    if hang is None: hang = ang + (90 if math.cos(math.radians(ang)) >= -.1 else -90)
    if level == 2: return ink(slung(IRON[0], hang, 5.5))
    h = math.radians(hang); o = 4.2 if small else 5; return move(ink(half(ang, hang, small)), math.cos(h) * o, math.sin(h) * o)
def strap(H, u, w, level):                          # what holds the stone: two bands over the forearm, under the fist
    n = (-u[1], u[0]); return {(round(H[0] - u[0] * b + n[0] * q), round(H[1] - u[1] * b + n[1] * q)): c for b, c in ((5.6, 'w'), (9.6, 'w')) for q in (-2, -1, 0, 1, 2)}
class Loads(Gear):
    """worn: which are on him (near wrist, far wrist, near ankle, far ankle); hang: the way each heavy side is drawn (None down); slip: px the
    wrist loads have slid toward the fist"""
    thigh = ('ybbn', 'bnn'); shin = ('ybbn', 'bnn')
    def __init__(s, level, worn=(1, 1, 1, 1), hang=(None,) * 4, slip=(0, 0)): s.level, s.worn, s.hang, s.slip = level, worn, hang, slip
class Trainer(Man):
    """long straight legs, the loads round wrists and ankles; the fist always lies over its load"""
    def __init__(s, *a, **k):
        was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = 18, 19
        try: super().__init__(*a, **k)
        finally: kit.ARM, kit.LEG = was
    def limb(s, n):
        if n == 0 and s.p.near and s.handat[0][0] > s.shoulder[0][0] + 9 and s.p.view != 'left':      # a blow of the near arm turns the shoulder ahead
            c, u = math.cos(math.radians(s.p.roll)), math.sin(math.radians(s.p.roll)); s.shoulder[0] = (s.shoulder[0][0] + 4 * c, s.shoulder[0][1] + 4 * u); s.handat[0] = reach(s.shoulder[0], s.tf(s.p.near), 18); d = math.dist(s.shoulder[0], s.handat[0]); s.elbow[0] = joint(s.shoulder[0], s.handat[0], *((6.6, 7.6) if d < 13.5 else (8, 10.4)), s.p.elbow[0]); s.arm_ang[0] = math.degrees(math.atan2(s.handat[0][1] - s.elbow[0][1], s.handat[0][0] - s.elbow[0][0]))
        g = s.gear; q = {}; sl = ('ybbn', 'bnn')[n]; fo = ('oou', 'uuw')[n]; bone(q, s.shoulder[n], s.elbow[n], 4, 4, sl); bone(q, s.elbow[n], s.handat[n], 3, 3, fo); out = ink(q); a = s.arm_ang[n]; E, H = s.elbow[n], s.handat[n]; d = math.dist(E, H) or 1; u = ((H[0] - E[0]) / d, (H[1] - E[1]) / d)
        if g.worn[n]:
            b = (6 - g.slip[n], 5 - g.slip[n], 8.5 - g.slip[n] * .4)[g.level - 1]; px = move(solid(g.level, round(a / 5) * 5, g.hang[n]), H[0] - u[0] * b, H[1] - u[1] * b); out = {**px, **out, **strap(H, u, b, 3)} if g.level == 3 else {**out, **px}
        h = {}; stamp(HANDS[s.p.hands[n]][n], H, a, h); out.update(ink(h)); return out
    def leg(s, n):
        g = s.gear; q = {}; F, K, H = s.footat[n], s.kneeat[n], s.hip[n]; up = s.p.roll or F[1] < -2.5; a = s.leg_ang[n]; A = F if up else (F[0] - .5, F[1] - 2); bone(q, H, K, 4.4, 4, g.thigh[n]); bone(q, K, A, 4, 3.4, g.shin[n]); b = {}
        if up and not 50 < a < 125: stamp('.rr\nwrr\n.rr\n.rr\n.rw' if not n else '.ww\nwww\n.ww\n.ww\n.ww', F, a, b)
        else: x, y = round(F[0]), round(F[1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('.rr..', 'rrrr.', 'wwwww') if not n else ('.ww..', 'wwww.', 'kwwww')) for i, c in enumerate(r, -2) if c != '.'})
        out = ink(q); out.update(ink(b)); d = math.dist(K, F) or 1; u = ((F[0] - K[0]) / d, (F[1] - K[1]) / d)
        if g.worn[2 + n]:
            o = 4.4 if g.level < 3 else 5.4; at = (F[0] - u[0] * o, F[1] - u[1] * o)
            px = move(solid(g.level, round(a / 5) * 5, (a + (90, -90)[n]) if g.level == 3 or up else (180, 0)[n], True), *at); out = {**px, **out} if g.level == 3 else {**out, **px}
            if up: out.update(ink(b))
        return out
def S_(**k): return Pose(**{**dict(sink=-8, feet=((-10, 0), (9, 0)), knee=(0, 0)), **k})
S = dict(                                            # near, far: fists as he stands (sink comes on top); near arm and leg lie before the trunk
    stand=S_(near=(-20, -5), far=(20, -11), elbow=(0, 0)),                    # the beam: one slanted line through both shoulders, a load under each end
    beam=S_(near=(-20, -11), far=(20, -6), elbow=(0, 0)),                     # the beam tipped the other way
    stand3=S_(sink=-11, near=(-20, -10), far=(20, -15), elbow=(0, 0), feet=((-8, 0), (9, 0))), beam3=S_(sink=-11, near=(-20, -14), far=(20, -11), elbow=(0, 0), feet=((-8, 0), (9, 0))),      # under the stones he carries his arms high: the legs stay free
    press=S_(sink=-7, lean=.32, near=(34, -11), far=(-14, -14), feet=((-15, 0), (9, 0)), front=(1, 0, 1, 0), elbow=(0, 0)),      # the whole man is one line from the back heel to the fist
    toss=S_(sink=-8, lean=-.14, near=(-19, -9), far=(13, -22), feet=((17, -21), (-2, 0)), knee=(-.3, 0), elbow=(0, 0)),         # the kick that throws an ankle load off
    light=S_(sink=-10, lean=.04, near=(-18, -9), far=(-12, -23), feet=((22, -15), (-7, -4)), knee=(-.2, .9), elbow=(0, 0)),     # nothing on him: off the ground, long
    last=S_(sink=-8, lean=.08, near=(-15, -13), far=(23, -13), feet=((-11, 0), (8, 0)), knee=(.2, 0)),            # out from under them: the last of the four blows
    low=S_(sink=-7, lean=-.12, near=(26, -4), far=(-15, -21), feet=((-9, 0), (12, 0)), elbow=(0, 0)),             # first swing: hip high, his chest up
    wide=S_(sink=-8, lean=-.35, near=(26, -17), far=(-18, -4), feet=((-6, 0), (12, 0)), elbow=(0, 0)),            # third swing: head high, he hangs back against it
    one=S_(sink=-9, lean=-.1, near=(-20, -10), far=(22, -14), feet=((-17, -11), (-1, 0)), knee=(.3, 0), elbow=(0, 0)),      # on one leg, the loads go round
    pull=S_(sink=-7, lean=.1, roll=46, near=(-14, -5), far=(18, -40), feet=((-8, 6), (1, 7)), knee=(.5, .2), elbow=(0, 0), head=(1, 1)),      # dragged through the air by his own fist
    fourth=S_(sink=-7, lean=.42, near=(34, -5), far=(-12, -17), feet=((-17, 0), (10, 0)), knee=(0, -.6), elbow=(0, 0)),      # the last blow, down from over his head
    free=S_(sink=-8, near=(-17, -8), far=(17, -13), feet=((-8, 0), (7, 0)), elbow=(0, 0)),                        # nothing on him: narrower, springs on his toes
    draw=S_(sink=-7, lean=-.2, near=(-22, -15), far=(18, -11), feet=((-13, 0), (8, 0)), elbow=(0, 0)),            # the load goes back first
    cross=S_(sink=-7, lean=.26, near=(-19, -13), far=(34, -15), feet=((-9, 0), (13, 0)), front=(0, 1, 1, 0), elbow=(0, 0)),
    ram=S_(sink=-7, lean=.34, near=(34, -9), far=(34, -18), feet=((-17, 0), (10, 0)), front=(1, 1, 1, 0), elbow=(0, 0)),
    lift=S_(sink=-8, lean=-.1, near=(-18, -8), far=(15, -15), feet=((7, -12), (-3, 0)), knee=(1, 0), elbow=(0, 0)),
    boot=S_(sink=-8, lean=-.06, near=(-18, -8), far=(-12, -21), feet=((22, -13), (-3, 0)), knee=(-.2, 0), elbow=(0, 0)),
    shin=S_(sink=-8, lean=-.12, near=(-18, -11), far=(14, -17), feet=((21, -4), (-5, 0)), knee=(-.2, 0), elbow=(0, 0)),
    heel=S_(sink=-8, lean=.02, near=(17, -21), far=(-17, -15), feet=((-2, 0), (22, -14)), knee=(0, -.2), front=(1, 0, 0, 1), elbow=(0, 0)),      # the far leg comes through, straight, the near fist before his chest
    landed=S_(sink=-4, lean=.04, near=(-18, -9), far=(18, -12), feet=((-10, 0), (9, 0)), knee=(.9, .9), elbow=(0, 0)),      # down on both feet, knees soft
    high=S_(sink=-8, lean=-.12, near=(-18, -10), far=(-13, -22), feet=((16, -26), (-2, 0)), knee=(-.2, 0), elbow=(0, 0)),
    up=S_(sink=-8, lean=.05, near=(-19, -14), far=(18, -18), feet=((-7, 5), (6, -5)), knee=(0, 1), elbow=(0, 0)),       # in the air, a leg gathered
    drop=S_(sink=-8, lean=.12, near=(-20, -16), far=(18, -20), feet=((5, 6), (-6, -7)), knee=(0, .6), elbow=(0, 0)),       # straight down, one leg like a post
    fling=S_(sink=-7, lean=.2, near=(33, -20), far=(-16, -10), feet=((-12, 0), (10, 0)), front=(1, 0, 1, 0), elbow=(0, 0)),
    hurt=S_(sink=-7, lean=-.12, near=(-20, -13), far=(20, -15), feet=((-13, 0), (10, 0)), elbow=(0, 0)),
)
