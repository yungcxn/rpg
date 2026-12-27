# weights_man.py: the man who trains in weights: the loads (sandbag cuff, iron collar, half a millstone) as small solids lit from the upper left,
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
def cuff(ang, long=5.2, side=None):                 # a long flat sandbag wound round a forearm or shin and laced: its sand has sunk to the lower side and the lower end. side: where it sags on an upright limb
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); flip = 1 if u > .25 or (abs(u) <= .25 and (side or 180) == 180) else -1; out = {}
    for x in range(-10, 11):
        for y in range(-10, 11):
            p, q = x * u + y * v, (-x * v + y * u) * flip; e = p / long
            if abs(e) > 1: continue
            hi, lo = 2.5 - .9 * e ** 4, 3 + 1.7 * (1 - (e - .25 * v) ** 2) - .8 * e ** 4
            if not -hi <= q <= lo: continue
            lit = (x * .5 + y) if abs(u) > .5 else (x + y * .3); lace = abs(q - .2) < 1.8 and round(p) % 3 == (0 if q < -.6 else 1 if q < 1 else 0) and abs(e) < .8
            out[x, y] = 'y' if lace else 'b' if lit < -1.3 else 'k' if q > lo - 1.1 and abs(e) > .55 else 'n'
    return out
def half(ang, hang, R=8.4, seed=1):                 # a broken half of a millstone, thick as a kerb: its torn flat side bound to the limb, its round side to hang; a corner is gone; pits and one crack, a strap of iron over it
    a, h = math.radians(ang), math.radians(hang); u, v = math.cos(a), math.sin(a); s = 1 if -v * math.cos(h) + u * math.sin(h) >= 0 else -1; px = {}; Q = math.ceil(R) + 2; turned = lambda x, y: (x * u + y * v, (-x * v + y * u) * s)
    def inside(x, y):
        p, q = turned(x, y); r = math.hypot(p, q * 1.08)
        return r < R - (soft(p * 2 + 30, q * 2 + 30, seed) > .72) and q > -3 + (soft(p * 1.8 + 20, seed, seed) - .5) * 3.2 and not (p > R * .3 and q > R * .28 and p * .9 + q > R * .98)
    for x in range(-Q, Q + 1):
        for y in range(-Q, Q + 1):
            if inside(x, y):
                p, q = turned(x, y); c = 'W' if not inside(x - 1, y - 1) else 'y'
                if abs(p + 2.6 - q * .35) < .6 and q > 1: c = 'n'
                elif soft(x * 1.9 + 9, y * 1.9 + seed * 3, seed + 6) > .7: c = 'b'
                elif not inside(x + 2, y + 2): c = 'b'
                if p < -R * .3 and q > R * .3 and soft(x + 5, y, seed + 3) > .62 and c != 'W': c = 'g'
                px[x, y] = c
    rim = {(x + i, y + j): 'n' for x, y in px for i, j in ((1, 1), (1, 2)) if (x + i, y + j) not in px}
    return {**rim, **px}
def solid(level, ang, hang=None, small=False):      # a load round the point where the arm runs through it. ang: the way of the arm (0 ahead, 90 down); hang: where its heavy side points (None: across the arm, down)
    if level == 1: return ink(cuff(ang, 4.6 if small else 5.2, hang))
    if level == 2 and small: return ink(stamp(IRON[1], (0, 0), 0 if abs(ang - 90) < 40 else ang - 90))
    if hang is None: hang = ang + (90 if math.cos(math.radians(ang)) >= -.1 else -90)
    if level == 2: return ink(slung(IRON[0], hang, 5.5))
    return ink(half(ang, hang, 5.8 if small else 8.4, 4 if small else 1))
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
        if g.worn[n]: b = 5 - g.slip[n]; out.update(move(solid(g.level, round(a / 5) * 5, g.hang[n]), H[0] - u[0] * b, H[1] - u[1] * b))
        h = {}; stamp(HANDS[s.p.hands[n]][n], H, a, h); out.update(ink(h)); return out
    def leg(s, n):
        g = s.gear; q = {}; F, K, H = s.footat[n], s.kneeat[n], s.hip[n]; up = s.p.roll or F[1] < -2.5; a = s.leg_ang[n]; A = F if up else (F[0] - .5, F[1] - 2); bone(q, H, K, 4.4, 4, g.thigh[n]); bone(q, K, A, 4, 3.4, g.shin[n]); b = {}
        if up and not 50 < a < 125: stamp('.rr\nwrr\n.rr\n.rr\n.rw' if not n else '.ww\nwww\n.ww\n.ww\n.ww', F, a, b)
        else: x, y = round(F[0]), round(F[1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('.rr..', 'rrrr.', 'wwwww') if not n else ('.ww..', 'wwww.', 'kwwww')) for i, c in enumerate(r, -2) if c != '.'})
        out = ink(q); out.update(ink(b)); d = math.dist(K, F) or 1; u = ((F[0] - K[0]) / d, (F[1] - K[1]) / d)
        if g.worn[2 + n]:
            o = 4.4 if g.level < 3 else 3.6; at = (F[0] - u[0] * o, F[1] - u[1] * o)
            out.update(move(solid(g.level, round(a / 5) * 5, (a + (90, -90)[n]) if g.level == 3 or up else (180, 0)[n], True), *at))
            if up: out.update(ink(b))
        return out
def S_(**k): return Pose(**{**dict(sink=-8, feet=((-10, 0), (9, 0)), knee=(0, 0)), **k})
S = dict(                                            # near, far: fists as he stands (sink comes on top); near arm and leg lie before the trunk
    stand=S_(near=(-20, -5), far=(20, -11), elbow=(0, 0)),                    # the beam: one slanted line through both shoulders, a load under each end
    beam=S_(near=(-20, -11), far=(20, -6), elbow=(0, 0)),                     # the beam tipped the other way
    press=S_(sink=-7, lean=.32, near=(34, -11), far=(-14, -14), feet=((-15, 0), (9, 0)), front=(1, 0, 1, 0), elbow=(0, 0)),      # the whole man is one line from the back heel to the fist
    toss=S_(sink=-8, lean=-.4, near=(-17, -6), far=(-15, -17), feet=((15, -24), (-3, 0)), knee=(-.3, 0)),         # the kick that throws an ankle load off
    light=S_(sink=-10, lean=-.25, near=(-17, -8), far=(-13, -17), feet=((22, -18), (-6, -3)), knee=(-.2, .8)),     # nothing on him: off the ground, long
    last=S_(sink=-8, lean=.2, near=(-12, -14), far=(22, -10), feet=((-12, -2), (6, 0)), knee=(.6, 0)),            # out from under them: the last of the four blows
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
    boot=S_(sink=-8, lean=-.28, near=(-18, -8), far=(-13, -17), feet=((22, -13), (-4, 0)), knee=(-.2, 0)),
    shin=S_(sink=-8, lean=-.12, near=(-18, -11), far=(14, -17), feet=((21, -4), (-5, 0)), knee=(-.2, 0), elbow=(0, 0)),
    heel=S_(sink=-8, lean=-.3, view='up', near=(-16, -8), far=(-14, -17), feet=((-3, 0), (22, -15)), knee=(0, .2), front=(0, 0, 0, 1)),      # turned, his back to us, the far heel
    high=S_(sink=-8, lean=-.42, near=(-18, -7), far=(-15, -18), feet=((17, -27), (-3, 0)), knee=(-.2, 0)),
    up=S_(sink=-8, lean=.05, near=(-19, -14), far=(18, -18), feet=((-7, 5), (6, -5)), knee=(0, 1), elbow=(0, 0)),       # in the air, a leg gathered
    drop=S_(sink=-8, lean=.12, near=(-20, -16), far=(18, -20), feet=((5, 6), (-6, -7)), knee=(0, .6), elbow=(0, 0)),       # straight down, one leg like a post
    fling=S_(sink=-7, lean=.2, near=(33, -20), far=(-16, -10), feet=((-12, 0), (10, 0)), front=(1, 0, 1, 0), elbow=(0, 0)),
    hurt=S_(sink=-7, lean=-.12, near=(-20, -13), far=(20, -15), feet=((-13, 0), (10, 0)), elbow=(0, 0)),
)
