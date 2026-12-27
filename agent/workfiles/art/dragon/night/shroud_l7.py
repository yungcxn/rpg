"""shroud_l7: Coal and Cloak. the hide of coal.py under the cloak of shroud.py: the cloak is the door of a furnace. shut, the cloak is black and red and the light stays in the coal: seams in breast, legs and slabs; thrown open it runs
once from the breast along every bone out into the red, violet beside them, and once back (far, swell). broken slabs instead of hair, coal ears, blue claws, his pale eye
CRACKS (part: crooked lines, along the limb 0 to 1, across -1 to 1): limbs(q) says where the limbs are this frame; heat(q, d) his light d px from the breast; glow(q, x, y) how much of it falls on the cloth. 1 one crack  2 half of him  3 all"""
from night import *
import shroud, coal, arms, head as head_
from arms import sol
COATS = ('black', 'white', 'violet', 'red')
def pale(q): return q.coat in ('white', 'pink', 'red')
def far(q):
    """how far from the breast his light has come, px: out once, back once"""
    t = q.t % LOOP; return 116 * (ease(t, 36, 56) - ease(t, 60, 81))
def swell(q, d): return clamp((far(q) - d) / 12) if d <= {1: 13, 2: 70, 3: 200}[q.lv] else 0
def heat(q, d):
    """a breath sends light out from the breast; it never goes out there; open, the front runs to the ends of him"""
    reach = {1: 13, 2: 30, 3: 200}[q.lv]
    if d > reach + 40 * (q.lv > 1) * q.glow: return 0
    t = q.t % LOOP; calm = 1 - bump(t, 36, 44, 78, 90); beat = (t + 8) % 48 / 48 * 90 - 6; low = {1: .42, 2: .46, 3: .5}[q.lv] * clamp(1.7 - d / {1: 24, 2: 28, 3: 34}[q.lv]) + .62 * math.exp(-((d - beat) / 7.) ** 2); burn = clamp((far(q) - d) / 8) * clamp(q.glow * 1.3)
    return max(low * calm, burn * (.66 + .16 * math.sin(d * .5 - t * .6) + .3 * clamp(1 - d / 30)))
def ember(q, v):
    if pale(q): return 'y' if v > .84 else 'b' if v > .22 else 'n'
    return 'F' if v > .8 else 'G' if v > .44 else 'H' if v > .16 else 'D'
def limbs(q):
    """part -> (rows x y radius, px from the breast to its root), as shroud draws them this frame"""
    L = q.lv
    if q.w:
        true = q.open; q.open = arms.pose(q)['late']; r = arms.rig(q); q.open = true; o = {}
        if q.side: o['trunk'] = (r.trunk[::-1], 0); o['neck'] = (r.neck, 3)
        else: o['trunk'] = ([(x, y, w * shroud.SLIM[L]) for x, y, w in r.trunk], 0)
        for n, (hip, foot, far, *_) in zip(('leg2', 'leg'), r.legs):
            if q.side: high = {1: 3, 2: 5, 3: 4.5}[L]; o[n] = ([(*hip, 3.6 + (L == 3)), (hip[0] + {1: 4, 2: 5, 3: 5}[L], mix(hip[1], foot[1], .5), 2.6), (foot[0] - 2.5, foot[1] - high, 2)], 26)
        w = shroud.ARMF[L]
        for n, a in (('arm', r.near), ('arm2', r.far)): o[n] = ([(*a.sh, w), (*a.el, w), (*a.kn, w * .7)], 8)
        return o
    V = (shroud.FOUR if q.side else shroud.FOURF)[L]; cr = {1: 1, 2: 2, 3: 2}[L] * bump(q.t, 24, 33, 34, 40); rise = {1: 1, 2: 2, 3: 3}[L] * q.open; up = lambda v, k=1.: (v[0], v[1] - (q.b - cr + rise) * k, v[2]); tail = [(x, y + math.sin(2 * math.pi * q.t / 48 - j) * j * .45, r) for j, (x, y, r) in enumerate(V['tail'])]
    if q.side: return dict(trunk=([up(v, j / 2) for j, v in enumerate(V['trunk'])][::-1], 0), neck=([up(v) for v in V['neck']], 3), leg=([up(V['fore'][0])] + V['fore'][1:], 6), leg2=(V['hind'], 24), tail=(tail, 30))
    F_ = [up(V['fore'][0])] + V['fore'][1:]; return dict(trunk=([up(v) for v in V['chest']], 0), leg=([(-x - 1, y, r) for x, y, r in F_], 6), leg2=(F_, 6), tail=(tail, 30))
SIDE4 = {1: dict(neck=[[(.0, -.9), (.35, -.1), (.55, -.8)]], leg=[]),
         2: dict(neck=[[(.0, -.2), (.3, -.9), (.55, .0), (.85, -.7)]], leg=[[(.05, .5), (.3, -.5), (.5, .4)]], leg2=[[(.1, .4), (.35, -.5), (.6, .4)]]),
         3: dict(neck=[[(.0, .1), (.22, -.8), (.5, .1), (.8, -.7)]], leg=[[(-.0, .7), (.24, -.6), (.46, .5), (.78, -.5)]], leg2=[[(.06, .7), (.3, -.6), (.5, .5), (.8, -.5)]], trunk=[[(.05, .0), (.3, -.6), (.5, .3), (.75, -.5), (1., .3)]], tail=[[(.08, -.6), (.3, .5), (.52, -.5), (.75, .4)]])}
CRACKS = {(False, True): SIDE4,
          (False, False): {1: dict(trunk=[[(-.2, .5), (.2, -.25), (.55, .3), (.9, -.2)]]), 2: dict(trunk=[[(.0, .7), (.2, -.4), (.5, .5), (.85, -.2)]], leg=[[(.08, -.6), (.35, .4), (.6, -.4)]]),
                           3: dict(trunk=[[(-.1, .6), (.15, -.35), (.45, .45), (.8, -.3)]], leg=[[(.0, .7), (.26, -.5), (.5, .5), (.8, -.4)]], leg2=[[(.1, -.6), (.42, .5), (.66, -.4)]], tail=[[(.2, -.5), (.45, .4), (.7, -.4)]])},
          (True, True): {1: SIDE4[1], 2: {**SIDE4[2], 'leg': [[(.05, .5), (.3, -.5), (.6, .4)]], 'arm': [[(.1, .5), (.4, -.4), (.7, .4)]]}, 3: {**SIDE4[3], 'tail': [], 'leg': [[(.05, .6), (.3, -.6), (.6, .4)]], 'arm': [[(.05, .5), (.35, -.4), (.62, .5), (.9, -.3)]]}},
          (True, False): {1: dict(trunk=[[(-.2, .5), (.2, -.25), (.55, .3), (.9, -.2)]]), 2: dict(trunk=[[(.0, .7), (.2, -.4), (.5, .5), (.85, -.2)]], arm=[[(.4, .4), (.7, -.4), (.95, .3)]]),
                          3: dict(trunk=[[(-.1, .6), (.15, -.35), (.45, .45), (.8, -.3)]], arm=[[(.3, .5), (.55, -.4), (.8, .4), (.97, -.2)]], arm2=[[(.4, -.4), (.65, .4), (.9, -.3)]])}}
FAMILY = dict(trunk=('trunk', 'neck'), neck=('neck', 'trunk'), leg=('leg', 'paw'), leg2=('leg', 'paw'), tail=('tail',), arm=('arm',), arm2=('arm',))
def rivers(q):
    """[(x, y, part, d, main)] every px of his cracks, d the way to the breast; main: the deep middle, else its side"""
    if hasattr(q, 'cracks'): return q.cracks
    o = []; K = limbs(q)
    for part, lines in CRACKS[q.w, q.side][q.lv].items():
        if part not in K: continue
        C = crv(K[part][0], 12); n = len(C) - 1
        def spot(u, v):
            i = min(n, max(0, round(u * n))); (x, y, r), (a, b, _), (c, d, _) = C[i], C[max(0, i - 2)], C[min(n, i + 2)]; m = math.hypot(c - a, d - b) or 1; return x - (d - b) / m * v * r, y + (c - a) / m * v * r
        for P in lines:
            P = [spot(*p) for p in P]; way = K[part][1]
            for a, b in zip(P, P[1:]):
                for x, y in arms.line(a, b): o.append((x, y, part, way + math.dist(a, (x, y)), True)); q.lv > 1 and o.append((x + 1, y, part, way + math.dist(a, (x, y)), False))
                way += math.dist(a, b)
    q.cracks = o; return o
def wrists(q):
    if hasattr(q, 'wr'): return q.wr
    if q.w: r = arms.rig(q); q.wr = [r.near.kn, r.far.kn]
    else:
        V = (shroud.FOUR if q.side else shroud.FOURF)[q.lv]; k = ease(q.open, 0, .7); x, y = mix(V['arm'][2], V['up'][2], k); fx, fy = V.get('far', (0, 0)); q.wr = [(x, y), (x + fx * .8, y + fy * .5) if q.side else (-x, y)]
    return q.wr
def glow(q, x, y):
    """the light of his cracks on the cloth at x y"""
    if not hasattr(q, 'suns'): q.suns = [(a, b, h) for a, b, _, d, main in rivers(q)[::4] for h in (swell(q, d),) if h > .12]
    R = {1: 40., 2: 60., 3: 85.}[q.lv]; return max((h * math.exp(-((x - a) ** 2 + (y - b) ** 2) / R) for a, b, h in q.suns), default=0)
def own(q, x, y, part): q.__dict__.setdefault('who', {})[x, y] = part
def hide(x, y, c, part, q):
    own(q, x, y, part)
    if part == 'finger':
        d = min(math.dist((x, y), w) for w in wrists(q)); v = heat(q, 24 + d * 1.1) if q.lv > 1 or d < 9 else 0
        if c in 'AB' and v > .3: return ember(q, v - .12)
    return c
def cloth(p, q):
    own(q, p.x, p.y, 'cloth')
    if not p.inside: return p.c
    if p.open < .3 and p.c == 'w' and type(p.wide) is int and p.wide == 4 and p.v > .3 + .25 * p.light: return 'r'          # from the front, shut: the red lining behind the legs is his other half
    g = glow(q, p.x, p.y)
    if p.open > .3 and q.lv > 1:                                   # along the bones
        d = min(math.dist((p.x, p.y), w) for w in wrists(q)); off = min(p.across, 1 - p.across) * p.wide
        if q.lv > 2 or d < 22: g = max(g, swell(q, 24 + d * 1.1) * math.exp(-(off / (2.6 + 3.4 * math.exp(-d / 12))) ** 2) * 1.05)
    if p.c == 'w': return 'p' if g > .6 else 'n' if g > .26 else 'w'
    return 'b' if g > .78 else 'p' if g > .24 else 'r'
def eye(q): return dict(E='y' if q.lv < 3 else 'b', S='W', V='k') if pale(q) else head_.EYE
def hair(q): return ''
def crack(x, y, q): return ember(q, heat(q, 12))
def coaly(q):
    if not hasattr(q, 'V'): q.V = types.SimpleNamespace()
def ears(q, x, y, side, up, s=1):
    """the coal's splinters; from the front the ears of the base, there the splinters are a helmet"""
    if not side: return head_.ears(q, x, y, side, up, s)
    coaly(q); out = []; rows = coal.S[q.lv].ears
    for i, (at, rest, risen) in list(enumerate(rows))[::-1]:
        turn, long, wide = mix(rest, risen, up); turn += 2 * q.h - (10 * bump(q.t % LOOP, 8, 10, 10, 14) * (1 - up) if i == 0 else 0)
        o = coal.shard(q, (x + at[0], y + at[1]), turn, long, wide, 20, broken=q.lv == 3 and i == 1, glow=(max(.35, .8 * q.glow) if i == 0 and q.lv > 1 else 0), name='ear')
        out.append(o)
    return out
SLABS = {1: [(.3, 5, 4.6, 128)], 2: [(.5, 6.5, 5.4, 112), (.82, 6.5, 5.2, 136)], 3: [(.54, 8, 6, 108), (.76, 8.5, 6.4, 126), (.96, 7, 5.6, 146)]}
def slabs(px, q, P, who):
    """slabs of coal that break through the cloak on his back; from the front one on each shoulder"""
    k = q.open; new = {}; far = [('cloth',), ()][k < .3]
    if q.side:
        n = len(P.back) - 1; rows = [(*P.back[round(u * n)], long, wide, turn, d) for d, (u, long, wide, turn) in enumerate(SLABS[q.lv])][::-1]; lift_ = {1: 1, 2: 1.5, 3: 2}[q.lv] * (1 - k)
        rows = [(x, y + 1 - lift_, long + 1, wide, turn - 8 * k, 8 + 8 * d) for x, y, long, wide, turn, d in rows]
    else: rows = [(x + s * -1, y + 2, (3, 5, 7)[q.lv - 1] * (1 - k), (3, 4, 5)[q.lv - 1], 90 - 32 * s, 10) for (x, y), s in zip(wrists(q)[::1 if wrists(q)[0][0] > 0 else -1], (1, -1))]
    for x, y, long, wide, turn, d in rows:
        if long < 2: continue
        o = coal.shard(q, (x, y), turn, long, wide, 0, glow=max(.62 - .012 * d, heat(q, d)) if q.lv > 1 else 0, name='plate'); o = {p: 'H' if c == 'A' and not pale(q) else c for p, c in o.items()}; o = {p: ember(q, {'F': .9, 'G': .6, 'H': .3}[c]) if c in 'FGH' else c for p, c in o.items()}; g = {}; lay(g, o); new.update(g)
    for p, c in new.items():
        if who.get(p) not in ('head', 'ear', 'arm', 'finger', 'claw') + far: px[p] = c
def after(px, q, P):
    coaly(q); who = getattr(q, 'who', {}); K = limbs(q)
    for k, c in list(px.items()):                                  # his claws are blue, not gold
        if c in 'so' and not any(who.get((k[0] + a, k[1] + b)) == 'head' for a in (-2, 0, 2) for b in (-2, 0, 2)): px[k] = 'y' if c == 's' else 'b'
    for main in (False, True):
        for x, y, part, d, m in rivers(q):
            if m != main or who.get((x, y)) not in FAMILY[part] or px.get((x, y)) not in tuple('ABCDFGHybn'): continue
            v = heat(q, d) - (0 if main else .3); c = ember(q, v)
            if pale(q): c = 'n' if main else 'b' if v > .1 and px[x, y] in 'ABC' else 'D'     # on white stone the light is the darker blue
            if c != 'D' or main: px[x, y] = c
    slabs(px, q, P, who)
def flat(put, q):
    """the crack each fist leaves, as the coal has it"""
    coaly(q); t = q.t % LOOP
    if q.w:
        for at, w, still in coal.SETS:
            age = (t - at) % LOOP
            if age > 40: continue
            u = types.SimpleNamespace(**vars(q)); u.t = min(at + age, still); u.b, u.h = q.b, q.h; r = arms.rig(u); a = (r.near, r.far)[w]; o = {p: 'W' if v > .84 else 'y' if v > .47 else 'b' if v > .2 else 'n' for p, v in coal.crack(q, age, at + w).items()}
            if o: put(o, round(a.kn[0]) + 1, 0 if q.side and w else 1)
FLAKES = ({(0, 0): 1, (1, 0): 1, (0, -1): 0, (1, -1): 1, (2, 0): 0}, {(0, 0): 0, (1, 0): 1, (1, -1): 1, (2, 0): 0, (2, -1): 0}, {(0, 0): 1, (0, -1): 1, (1, -1): 0, (1, 0): 0, (0, -2): 0})
def over(put, q):
    """as the door flies open hot flakes of coal fall out of it, go dark and lie down"""
    if q.lv < 3: return
    def flake(age, s):
        x = (noise(s, 1) * 1.7 - 1.05 if q.side else noise(s, 1) * 2 - 1) * 32; up = 24 + 26 * noise(s, 3) - age * .7 - age * age * .008; hot = .9 - age / 26
        if up < 0: up = 0
        put({p: ember(q, hot) if hot > .2 and c else 'kn'[c] for p, c in list(FLAKES[s % 3].items())[:max(0, 5 - max(0, int(age) - 48) // 2)]}, x + (3 * math.sin(age * .2 + s) if up else 3 * math.sin(s)), 1, up)
    bits(q, [(46, 1), (48, 5), (50, 6), (53, 3), (57, 7), (61, 8), (64, 9)], 60, flake)
