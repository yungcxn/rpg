# set_g.py: the lantern crown: a cage of gold with a live flame in it, its light falls in bands over a navy king
from parts_g import *
NAME = 'the lantern crown'; LINE = 'The crown is his light: a fire lives in a cage of gold, and what it shines on turns from night blue to gold.'
LEVELS = ('embers behind three small windows in the band, a short night blue cape', 'a lantern: bars, a tall flame inside, light on hair and shoulders, a cape to the ground', 'the cage has burst open into a fire bowl: the flame stands over it, light runs down to the hem, sparks catch in the cloth')
C1 = """......kk......
.....kWok.....
.kk..ksok..kk.
kWsk.ksok.ksok
kssokksokkoouk
kskksskkookkuk
ks**ks**ok**uk
ks**ks**ok**uk
kkssssoooouukk
..kkkkkkkkkk.."""
C2 = """.......kk.......
......kWok......
....kkksukkk....
...ksssooouuk...
..kkkkkkkkkkkk..
..ks**u**u**uk..
..ks**u**u**uk..
..ks**u**u**uk..
kkks**u**u**ukkk
kWks**u**u**ukok
ksssssWssooooouk
kkorooorWooorukk
..kkuuuuuuuukk..
....kkkkkkkk...."""
C3 = """.k............k.
ksk..........kuk
kWk.k......k.kuk
ksokok****kukouk
.ksoko****ukouk.
.kso*o****u*ouk.
..ks*o****u*uk..
..kso*o**u*ouk..
k.kso*o**u*ouk.k
kkkssssssooookkk
ksssWssssoooouuk
kkorooorWooorukk
..kkuuuuuuuukk..
....kkkkkkkk...."""
TONGUES = ((0, 16, 3.4, 0.), (-3, 9.5, 2.2, .33), (3, 11.5, 2.2, .66))
def heat(x, y, base, t, tongues=TONGUES, big=1.):      # the flame: tongues that swell low, thin out and lick from side to side
    best = None
    for cx, h, w, f in tongues:
        h = big * (h + 1.4 * wave(t, 3, f)); k = (base - y) / h
        if not -.1 <= k <= 1: continue
        lean = 1.7 * k * wave(t, 3, f - .7 * k); wide = w * max(.16, (1 - k) ** .85 * (.8 + .55 * math.sin(math.pi * min(1, max(0, k) * 1.7)))); q = abs(x + .5 - cx - lean) / wide
        if q <= 1: q = q + max(0, k - .45) * .9; best = q if best is None else min(best, q)
    return None if best is None else 'W' if best < .3 else 's' if best < .58 else 'o' if best < .85 else 'r'
def crown(level, d, b, t):
    if level == 1:
        a, c = ('Wr', 'sr') if wave(t, 2) > .3 else ('sr', 'or') if wave(t, 2) > -.5 else ('or', 'rr')
        return grid(C1, -7, -25 + b, lambda x, y: (a if x in (-1, 0) else c)[(y + b) % 2]), {}
    if level == 2:
        f = lambda x, y: heat(x, y, -20 + b, t, ((0, 5.2, 2.7, 0.), (-3, 1.8, 1., .33), (3, 2.4, 1., .66))) or 'k'; return grid(C2, -8, -29 + b, f), {}
    fl = {(x, y): c for x in range(-9, 9) for y in range(-42, -19) if (c := heat(x, y - b, -20, t))}
    g = grid(C3, -8, -29 + b, lambda x, y: '*'); inner = {p for p, c in g.items() if c == '*'}; g.update({p: 'k' for p in inner})
    return g, {p: c for p, c in rim({p: c for p, c in fl.items() if p not in g or p in inner}).items() if (p not in g or p in inner) and p[1] < -19 + b}
BAND = ({'b': 's', 'n': 'o', 'u': 's', 'w': 'u', 'o': 's'}, {'b': 'o', 'n': 'u', 'w': 'u'}, {'b': 'u', 'n': 'w'})
def lit(px, level, t, b):                             # light from above in clear bands, its edge breathes
    if level == 1: return px
    R = ((11.6, 13.2, 15.4) if level == 2 else (13.6, 16.8, 21.5)); f = .45 * wave(t, 3) + .25 * wave(t, 5); out = {}
    for (x, y), c in px.items():
        q = math.hypot((x + .5) * .75, y - b + 22) - f - (.8 if x < 0 else -.6); m = next((i for i, r in enumerate(R) if q < r), None); out[x, y] = c if m is None else BAND[m].get(c, c)
    return out
def hair(head, b, level): return {p: 'o' if level > 1 and c == 'u' and p[1] <= (-16 if level == 2 else -15) + b else c for p, c in head.items()}    # only the light strands catch the fire, the dark ones stay hair
FOLD = [(.12, 'b'), (.3, 'n'), (.42, 'b'), (.62, 'n'), (.7, 'k'), (.84, 'n'), (1, 'k')]
TRUNK = ("nbbsonnn nbbknnnn nbbsnnnn nbbknnnn nbbsnnnn nbbknnnn nbbsnnnn nbbknnnn", "sbbWsnno bsbbnnon bbsbnonn bbssoonn bbsknonn bbskkonn bsbkknon bskkkkon", "ssoWsouu bssWsoun nbsoounn nbssoonn nbskkonn bsbkknon bskkkkon sskkkkoo")
SPARK = ('.s sW', 'sW os', '.s oo', '.o r.', 'u')
def dress(fr, level, t, head):
    b, d, br = fr.bob, fr.dir, breath(fr, t); s = shift(t, fr.act, d); walk = fr.act == 'walk'; sw = SW[fr.i] if walk else 0
    crw, flame = crown(level, d, b - 1, t); behind, body, front = {}, {}, {}; edge = 'uos'[level - 1]
    leg = legs(fr, dict(r='n', u='u', w='w', o='u', p='n', i='n', e='u', s='u'), -3)
    def hem(c, deep):                                 # a gold hem that follows the lowest px of the cloth
        lo = {}
        for (x, y) in c: lo[x] = max(lo.get(x, -99), y)
        for x, y in lo.items():
            c[x, y] = edge if x < 2 else 'u' if level < 3 else 'o'
            if deep > 1 and x % 3 == 0: c[x, y - 2] = 'o'
            if deep > 1 and level == 3 and x % 3 != 1: c[x, y - 1] = 'o' if x < 2 else 'u'
            if level == 3 and (x * 5 + t) % 24 in (0, 1): c[x, y] = 'W'
    if d == 'down':
        top = -10 + b + br
        K = {1: [(top, -7, 6), (-1, -9, 8)], 2: [(top, -7, 6), (-5, -8, 7), (0, -10, 9)], 3: [(top - 1, -8, 7), (-6, -9, 8), (0, -11, 10)]}[level]
        c, sp = cloth(K, [(.08, 'b'), (.2, 'n'), (.3, 'k'), (.7, 'k'), (.8, 'n'), (.86, 'k'), (.95, 'n'), (1, 'k')], lambda y: s(max(0, y - top) / 10), lambda x: -(abs(x) < 6) + (level == 3 and abs(x) > 8)); hem(c, 1 if level < 3 else 2)
        behind = c; tr = rim(rows(-4, top, TRUNK[level - 1]))
        al = rim(limb(-6, top + 1, -6 - (level == 3), top + 6 + sw, 'b', 'n', 'ou')); ar = rim(limb(4, top + 1, 4 + (level == 3), top + 6 - sw, 'n', 'n', 'uu')); body = {**leg, **tr, **al, **ar}
        if level > 1: front = lit(rim(rows(-7, top, "bbbn......nnnn bbbn......nnnn bbn........nnn") if level == 2 else rows(-8, top - 1, "bbbbb......nnnnn bbbbb......nnnnn bbbbn......nnnnn bbn..........nnn")), level, t, b)
        behind = lit(behind, level, t, b)
    elif d == 'up':
        top = -11 + b + br
        K = {1: [(top, -4, 3), (top + 2, -7, 6), (0, -9, 8)], 2: [(top, -4, 3), (top + 2, -7, 6), (0, -9, 8)], 3: [(top, -4, 3), (top + 1, -8, 7), (-2, -8, 7), (3, -10, 9)]}[level]
        jag = {1: lambda x: -(abs(x) > 6), 2: lambda x: -(abs(x) // 5), 3: lambda x: -(abs(x) // 4)}[level]
        c, sp = cloth(K, FOLD, lambda y: s(max(0, y - top) / (10 if level < 3 else 14)) * (1 if level < 3 else 1.5), jag, lambda y: .03 * math.sin(y * .5 + t * math.pi / 12)); hem(c, (1, 2, 2)[level - 1])
        body = {**leg, **rim(lit(c, level, t, b))}
        if level > 1: front = lit(rim(rows(-7, top + 1, "bbbbbbbnnnnnnn bbn........nnn") if level == 2 else rows(-8, top + 1, "bbbbbbbbnnnnnnnn bbbbn......nnnnn bn............nn")), level, t, b)
    else:
        top = -10 + b + br; pull = 2 if walk else 0
        tr = rim(rows(-3, top, ("bbbnos bbbnnn bbbnos bbbnnn uuuuso bbnnnn bbnnnn bbnnnn", "bbbnsW bbbnos bbbnos uuusWo bbbnos bbnnos bbnnos bnnnso", "ssooWo bbssoo bbbsoo uussWo bbnnos bbnnos bnnnso bnnsso")[level - 1])); arm = rim(limb(-1, top + 1, sw - 1, top + 6, 'b', 'n', 'ou'))
        K = {1: [(top, -5, -1), (0, -8 - pull, -3)], 2: [(top, -5, -1), (-6, -7 - pull, -3), (0, -9 - pull * 2, -3)], 3: [(top - 1, -6, -1), (-6, -7 - pull, -3), (1, -12 - pull, -4)]}[level]
        c, sp = cloth(K, [(.22, 'b'), (.45, 'n'), (.6, 'b'), (.85, 'n'), (1, 'k')], lambda y: -abs(s(max(0, y - top) / 10)) if walk else s(max(0, y - top) / 10)); hem(c, (1, 1, 2)[level - 1])
        body = {**leg, **tr, **rim(lit(c, level, t, b)), **arm}
        if level > 1: front = lit(rim(rows(-5, top, "bbbbbn bbbbnn .bbnn." if level == 2 else "bbbbbbn bbbbbnn .bbbnn.")), level, t, b)
    front = {**front, **hair(head, b, level), **crw}; behind = {**plug(behind, body, front), **rim(behind)}; back = {'right': -1}.get(d, 0) * walk; glow, ground = dict(flame), {}
    if level > 1:
        n = 2 if level == 2 else 5; y0 = -29 if level == 2 else -36
        glow.update(drift(SPARK, t, n, lambda i, k: ((-4, 3, -1, 5, -6)[i] + 3 * math.sin(k * 5 + i * 2) + back * 16 * k, y0 + b - (8 + i * 1.5) * k)))
    if level == 3: ground = patch(t, fr.act, d, 15 + wave(t, 3), 6.5, ('l.l .l.', 'l. .l', 'l'), cy=1)
    return Look(body, behind, front, glow, ground)
dress = turned(dress)
