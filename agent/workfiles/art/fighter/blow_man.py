# blow_man.py: the man of The One Blow: what he wears on the one fist (Iron), his chest to us with the face ahead (view 'chest'),
# his stance and the poses of both sets. the kit (man.py, scene.py) is only subclassed
from scene import *
import man as kit
kit.FRONT.setdefault('chest', (1, 1, 1, 1)); kit.FRONT.setdefault('drive', (1, 0, 1, 0))     # drive: side on, the near shoulder thrown ahead with the blow
kit.HANDS.setdefault('spread', kit.HANDS['palm'])
def chest(level, i, hip):                           # trunk from the front, head from the side: he stands open and looks at the foe
    return torso(level, 'down', i, hip)[0], torso(level, 'right', i, hip)[1]
def drive(level, i, hip): return torso(level, 'right', i, hip)
class Open(Man):
    solid = frozenset()
    def __init__(s, *a): was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = ARMS, LEGS; super().__init__(*a); kit.ARM, kit.LEG = was
    def limb(s, n):                                 # with his chest to us both arms are lit
        g = s.gear; q = {}
        if n == 0:                                   # sleeve, forearm and the one fist are one shape: an ink line at the wrist made a pail of it
            bone(q, s.shoulder[0], s.elbow[0], 4, 4, g.sleeve[0]); bone(q, s.elbow[0], s.handat[0], *((3.6, 3.6) if s.p.view != 'drive' or s.gear.level < 2 else (4, 2.6)), g.fore[0]); q.update(g.hand(s.handat[0], s.arm_ang[0], 0, s)); return ink(q)
        if s.p.view not in ('chest', 'drive'): return super().limb(n)
        bone(q, s.shoulder[1], s.elbow[1], 4, 4, g.sleeve[1]); bone(q, s.elbow[1], s.handat[1], 3, 3, g.fore[1]); out = ink(q)
        h = block(SPREAD, s.handat[1], 0) if s.p.hands[1] == 'spread' else block(BARE, s.handat[1], s.arm_ang[1]) if s.p.hands[1] == 'fist' else block(BAREPALM, s.handat[1], 0); out.update(ink(h)); return out
    def build(s, out, i, k, sk, tf, chains):
        if s.p.view not in ('chest', 'drive'): return super().build(out, i, k, sk, tf, chains)
        p = s.p; L = s.level; T, H = (chest if p.view == 'chest' else drive)(L, i, True)
        if p.view == 'drive': a = s.shoulder[0] = (s.shoulder[0][0] + 6, s.shoulder[0][1]); b = s.handat[0] = reach(a, tf(p.near), 22); e = s.elbow[0] = joint(a, b, 10.4, 11.8, p.elbow[0]); s.arm_ang[0] = math.degrees(math.atan2(b[1] - e[1], b[0] - e[0]))
        T = {(round(x - (y + 5) * k) if y < -5 else x, y): c for (x, y), c in T.items()}
        T, H = move(T, 0, sk), move(H, p.head[0] + 10 * k, p.head[1] + sk); fr = p.front or kit.FRONT[p.view]; arms = [s.limb(0), s.limb(1)]; legs = [s.leg(0), s.leg(1)]; tail = {}
        for c in chains or (): tail.update(cloth(c))
        if not chains: tail = move(tails(L, i), p.head[0] + 10 * k, p.head[1] + sk)
        lay = lambda q: out.update(q) if q else None
        lay(ink(tail) if tail else None); [lay(legs[n]) for n in (1, 0) if not fr[2 + n]]; [lay(arms[n]) for n in (1, 0) if not fr[n]]
        [lay(legs[n]) for n in (1, 0) if fr[2 + n]]; lay(ink(T)); lay(ink(H)); s.solid = set(out) | set(arms[0]); [lay(arms[n]) for n in (1, 0) if fr[n]]
# the one fist, knuckles ahead; at rest it is turned a quarter, knuckles down (never up, never at his mouth)
BARE = '.oso.\nosoou\nsouow\noooou\n.uuw.'
HANG = {1: '.ooou.\nyWyybn\nsoooou\nyyWybb\nsowoow\n.ouuw.', 2: '.bnnk.\nybnnnk\nybbnnk\nkkkkkk\nbnbnbk\nbnnknk', 3: '.bnnk.\nyWnnnk\nybWWnk\nkkkWkk\nbnyWbk\nbnnknk'}      # knuckles down: four of them in a row, creases between
FIST = {l: ('\n'.join(''.join(r[x] for r in t.split()) for x in range(6)), t) for l, t in HANG.items()}
STRIKE = {2: '.nbyyb.\nbbbyybk\nnnnkkyb\nnbbbbbk\nnnnkkyb\nknbbbbk\n.kknnk.', 3: '.nbWWy.\nbbyWybk\nnWnkkWy\nnnWybbk\nWWnkkyb\nknbWbbk\n.kknnk.'}      # in the blow, side on: knuckles stand out before the arm, else arm and fist are a barrel
def block(text, at, ang):                           # a fist drawn twice, ahead and down; back and up are its mirrors, so no px is lost
    a, d = text if isinstance(text, tuple) else (text, text); q = round(ang / 90) % 4; R = (a if q in (0, 2) else d).split(); R = [r[::-1] for r in R] if q == 2 else R[::-1] if q == 3 else R; h, w = len(R), max(map(len, R)); x0, y0 = math.floor(at[0] - w / 2 + .5), math.floor(at[1] - h / 2 + .5)
    return {(x0 + x, y0 + y): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
# plates of the iron that have come off the arm and hang beside it (level 3): along the bone from the elbow, across it, the drawing
PLATES = ((-7, 4.5, 'y..\nbb.\nnnb\n.nk'), (-1, 5, 'y..\nWb.\n.nn'), (4, 5, 'yb.\n.Wn\n..k'))
BAREPALM = '..so..\n.sooo.\n.ooou.\noooou.\nooooos\noooouu\n.oouu.'      # the free hand, open: a push
SPREAD = 's.s.o...\ns.o.o..s\no.o.o.oo\noooooou.\nooooou..\n.ouuu...'      # the free hand let go: four fingers apart, ink between them
class Iron(Gear):
    """the one fist is the near one: 1 bound in grey cloth, 2 iron skin to the elbow, 3 iron to the shoulder, cracked, white light in the cracks"""
    def __init__(s, level, open_=1.0):
        s.level, s.open = level, open_; s.fistless = (True, False)
        s.fore = (('oou', 'bnnk', 'bnnk')[level - 1], 'oou'); s.sleeve = (('ybbn', 'ybbn', 'bnnk')[level - 1], 'ybn')
    def hand(s, at, ang, which, man):
        if which: return {}
        a, b = man.elbow[0], man.handat[0]; d = math.dist(a, b) or 1; u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); v = (-u[1], u[0]); P = lambda k, o: (round(a[0] + u[0] * k + v[0] * o), round(a[1] + u[1] * k + v[1] * o)); px = {}
        if s.level == 1: px.update({P(d - 5, o): 'yWybn'[o + 2] for o in range(-2, 3)})
        if s.level == 2: px.update({P(k, o): 'n' for k, o in ((-2, 0), (-3, 1), (-1, -1), (-4, 1))})
        if s.level == 3: px.update({P(k, o): c for k, o, c in ((-5, 1, 'y'), (-4, 0, 'W'), (-3, 0, 'W'), (-2, 1, 'y'), (-1, 0, 'W'), (0, 0, 'W'), (1, -1, 'y'), (2, 0, 'W'), (3, 0, 'W'), (4, 1, 'W'), (0, 1, 'y'), (1, 1, 'y'))})
        px.update(block(STRIKE[s.level] if s.level > 1 and man.p.view == 'drive' else FIST[s.level], at, ang)); return px
    def on(s, man):
        if s.level < 3 or not s.open: return {}
        a, b = man.elbow[0], man.handat[0]; d = math.dist(a, b) or 1; u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); v = (-u[1], u[0]); px = {}
        for k, o, t in PLATES: px.update(ink(block(t, (a[0] + u[0] * k + v[0] * o * s.open, a[1] + u[1] * k + v[1] * o * s.open), 0)))
        return {p: c for p, c in px.items() if p not in man.solid}
LEGS, ARMS = 22, 21                                  # he stands up tall on long legs (squatting he was a man on a toilet, 12-27); both fists hang
K_ = dict(elbow=(1, -1), knee=(-.3, -.4))
STAND = Pose(view='chest', sink=-10, lean=.02, near=(-13, 1), far=(12, 0), feet=((-9, 0), (8, 0)), head=(1, -1), **K_)     # like a man at a duel: legs apart, both arms hanging clear of him, the one fist heavy
W_ = STAND.but; GO = Pose(sink=-10, lean=.05, near=(-11, 0), far=(10, -1), **K_)
# pokes: his feet stay, the one fist hangs where it hung
JAB = W_(sink=-7, lean=.2, far=(25, -5), near=(-14, 0), feet=((-13, 0), (8, 0)))
TOE = W_(sink=-9, lean=-.16, far=(8, -4), near=(-15, 0), feet=((-6, 0), (20, -10)), front=(1, 0, 1, 1))
HEEL = W_(sink=-9, lean=.3, far=(16, -8), near=(-9, -1), feet=((5, 0), (-21, -9)), front=(1, 0, 1, 0), head=(-1, 0))
SHOVE = W_(sink=-6, lean=.24, near=(-15, -1), far=(24, -5), hands=('fist', 'palm'), feet=((-15, 0), (8, 0)))
KNEE = W_(sink=-10, lean=-.05, far=(13, -8), near=(-14, 0), feet=((-6, 0), (11, -9)), knee=(-.3, -1), front=(1, 0, 1, 1))
OPENS = W_(sink=-10, lean=-.05, far=(17, -6), near=(-15, 0), hands=('fist', 'palm'), head=(0, -2))      # the free hand opens: go
LETGO = W_(sink=-10, lean=-.1, far=(20, -14), near=(-15, 0), hands=('fist', 'spread'), head=(0, -2), feet=((-11, 0), (9, 0)))
# the draw: the fist goes back and out, low, then level, then high behind him; the other arm measures the way
DRAW = (W_(sink=-9, near=(-17, -1), far=(14, -4), feet=((-11, 0), (8, 0))), W_(sink=-8, lean=-.05, near=(-21, -5), far=(17, -7), feet=((-13, 0), (8, 0)), elbow=(-1, -1)), W_(sink=-6, lean=-.12, near=(-20, -13), far=(19, -8), feet=((-15, 0), (9, 0)), elbow=(-1, -1)))
BLOW = Pose(view='drive', sink=-4, lean=.32, near=(30, -8), far=(-14, -7), elbow=(1, -1), feet=((-18, 0), (10, 0)), knee=(-.4, -.7), head=(1, 0))
LOW = Pose(view='drive', sink=-5, lean=.16, near=(25, 0), far=(-13, -5), elbow=(1, -1), feet=((-18, 0), (10, 0)), knee=(-.4, -.6), head=(1, 0))      # after it: the fist sinks and points down the furrow
HIGH = Pose(view='drive', sink=-8, lean=.2, near=(28, -3), far=(-13, -4), elbow=(1, -1), feet=((-14, 0), (9, 0)), knee=(-.3, -.5), head=(1, 0))      # at a big one: its chest
LAID = Pose(view='drive', sink=-8, lean=.12, near=(25, -4), far=(-12, -2), elbow=(1, -1), feet=((-11, 0), (8, 0)), knee=(-.3, -.5), head=(1, -1))     # b: the fist is only laid on the first one, he stays upright
STAMP = W_(sink=-9, lean=-.04, near=(-15, 0), far=(9, -3), feet=((-6, 0), (13, -9)), knee=(-.3, -1), front=(1, 0, 1, 1))
