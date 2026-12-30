# set_DK_d.py: the black plate: a tyrant shut in his armour, crown and helm one piece of iron, one burning slit. he is heavy: the ground is burnt where he steps
from parts_c import *
NAME = 'the black plate'
LINE = 'A tyrant welded into black iron: crown and closed helm are one piece, one burning slit, spiked shoulders, a torn cape. The ground is scorched where he steps.'
LEVELS = ('black plate, a spiked iron crown grown out of the helm, his steps press black marks', 'a taller crown, two rows of shoulder spikes, the seams glow, his prints smoulder', 'he is a furnace: the breast has split and burns, fire licks out of the slit, the cape burns from the hem up, his prints are on fire')
HELM = {1: '........k .k..k..kb kbk.kbkkb kybkkbkby .kybbybyb .kbnnnnbb .kkkkkkkk .kybbbbbn .kbkkkkkk .kbkrroos .kbnkkkkk .kbbnnnnk ..kbnknkb ...kkbnbn .....kkkk',
        2: '........k .k..k..kb kbk.kbkkb kybkkbkby kybbkbkby .kybbybyb .kbrnnrnr .kkkkkkkk .kybbbbbn .kbkkkkkk .kbkrroos .kbnkkkkk .kbbnnnnk ..kbnknkb ...kkbnbn .....kkkk',
        3: '.........k k...k...ko kk..kk..kb kok.kok.kb kybkkybkky .kybkybkby .kybbybbyb ..kybbbbyb ..kbonnonb ..kkkkkkkk ..kybbbbbn ..kbkkkkkk ..kbkroosW ..kbkrroos ..kbnkkkkk ..kbbnnnnk ...kbnknkb ....kkbnbn ......kkkk'}
SH = '.kybbbbbbbbbbbk .kybbbnnkkkkkkk .kybbbnnkrroosk .kybbnnnnkkkkkk .kkbnnnnbbnbnk. ..kbbnnkbnknk.. ...kkbbknbnk... .....kkkkkk....'
SIDEHELM = {1: '...k....k....k. ..kbk..kbk..kbk ..kybkkybbkkbbk .kyybbybbbbbbk. .kybbnbbnbbnbk. .kkkkkkkkkkkkkk ' + SH,
            2: '..k.....k.....k ..kbk..kbk..kbk ..kbbk.kybk.kbk .kybbkkybbkkbbk .kyybbybbbbbbk. .kybrnbbrbbnrk. .kkkkkkkkkkkkkk ' + SH,
            3: 'k.......k.....k kk.....kok...kk kok..k.kbk..kok kybkkkkybkkkbbk .kybkokybbkkbk. .kyybybybbbbbk. .kyybbybbbbbbk. .kybonbbobbnok. .kkkkkkkkkkkkkk ' + SH.replace('.kybbbnnkkkkkkk', '.kybbbnnkkkkkkk').replace('.kybbnnnnkkkkkk', '.kybbnnnkrroosk .kybbnnnnkkkkkk')}
PAUL = {1: 'k....... kk.kkk.. kbkybbk. .kybbbnk kybbnnnk kbbnnnnk .knnnkk. ..kkk...',
        2: 'k..k..... kk.kk.... kbkkbkkk. .kbkybbbk .kybbbnnk kybbbnnnk krrrrrrrk kbbnnnnk. .knnnnkk. ..kkkk...',
        3: 'k...k..... kk..kk.... kok.kok... .kbkkbkkk. k.kybybbbk kkkybbbnnk .kybbbnnnk krooroorrk kybbnnnnk. krrorrork. .kbnnnkk.. ..kkkk....'}
CHEST = {1: 'kknnnn kybbbn kybbnk kbbnnb kkkkkk kbnnkr kkbnnk', 2: 'kknnnn kybbbn kybbnr kbbnrr kkkkkk krrrko kkbnnk', 3: 'kknnro kybbro kybros kbbrsW kkkros krrrko kkbnrk'}
BACKP = 'kknnnn kbbnnn kbnnnn kbnnnk kkkkkk kbnnkk kkbnnk'
ARM = {1: 'kybnk kbbnk kkkkk kybnk kbnnk .kkk.', 2: 'kybnk kbbnk krrrk kybnk kbnnk .kkk.', 3: 'kybnk kbbnk krork kybnk krnrk .kkk.'}
LEG = {1: 'kybbk kybnk kkkkk kybnk kbbnnk .kkkk.', 2: 'kybbk kybnk krrrk kybnk kbbnnk .kkkk.', 3: 'kybbk krork kkkkk kybnk krrork .kkkk.'}
SIDEB = {1: '.kkkkkkkkk. kybbbbbbnnk kybbbbbnnnk kbbbbnnnnnk .kbbnnnnnk. .kkkkkkkkk. .kbbnnnkrk. .kbnnnnkkk.', 2: '.kkkkkkkkk. kybbbbbbnnk kybbbbbnnrk kbbbbnnnrrk .kbbnnnnnk. .kkkkkkkkk. .krrrrrkok. .kbnnnnkkk.', 3: '.kkkkkkkkk. kybbbbbbrok kybbbbbrosk kbbbbnnrosk .kbbnnnrok. .kkkkkkkkk. .krrrrrkok. .kbnnnnkkk.'}
SPAUL = {1: 'k........... kk...kkkk... kbk.kybbbkk. .kbkybbbbbnk ..kybbbbnnnk .kybbbbnnnnk .kbbnnnnnnk. ..knnnnnnk.. ...kkkkkk...',
         2: 'k...k....... kk..kk..k... kbk.kbk.kk.. .kbkkbkkbk.. ..kbkybbbbk. .kkybbbbbbnk .kybbbbbnnnk .krrrrrrrrrk .kybbbnnnnnk .krrrrrrrrk. ..knnnnnnk.. ...kkkkkk...',
         3: 'k....k.....k. kk...kk...kk. kok..kok..kok kbbk.kbkk.kbk .kbbkybbbkkbk k.kybbbbbbnnk kkkybbbbbnnnk .krooroooroork .kybbbbnnnnnk .krrorrorrork .kybbnnnnnnk. ..knnnnnnnk.. ...kkkkkkk...'}
FIRE = ('.s. sWs oso .r.', '.s. ss. oor .r.', 's.. .o. ro. .w.', 'o.. .r. w..')
SPARK = ('.s. oWo .r.', 's.. .o. .r.', 'o. .r', 'r. .w')
def right(px, m=DARK): return {(-1 - x, y): m.get(c, c) for (x, y), c in px.items()}
IRON = {'y': 'b', 'b': 'n', 'n': 'n'}
def jag(seed, amp): R = random.Random(seed); T = [(R.uniform(-1, .2) if i % 2 else R.uniform(0, .7)) * amp * (.6 if i in (0, 12) else 1) for i in range(13)]; return lambda u: T[min(12, max(0, int((u + 1) * 6.5)))]
def iron(px, side=False):                             # black iron: a cold edge where the light comes from, blue planes; the far half keeps only a dim edge
    o = {}
    for (x, y), c in px.items():
        up = px.get((x, y - 1), 'k') == 'k'; lit = up or px.get((x - 1, y), 'k') == 'k'; far = px.get((x + 1, y), 'k') == 'k'
        if c == 'y': c = 'y' if lit and (x + y) % 3 == 0 else 'b'
        elif c == 'b': c = 'b' if lit else 'n'
        elif c == 'n': c = 'n' if (x > -1 and not side and (up or far)) or (side and up) else 'k'
        o[x, y] = c
    return o
def mark(level):                                     # a boot's scorch: a torn blot, not a ball
    def f(age, n):
        A = '..kk.. wkkkkw .kkwkk ..w...'; B = '..kw.. .kkwk. w.kkw. ..w...'; C = '..w... .k.w.. ...kw.'; D = '..w... w..w..'
        if level == 1: g = A if age < .4 else B if age < .65 else C if age < .85 else D
        elif level == 2: g = '..kk.. wkrokw .krrkk ..w...' if age < .25 else '..kk.. wkrkkw .kwrkk ..w...' if age < .55 else B if age < .75 else C if age < .9 else D
        else: g = '..s... .ss.o. .osoo. wkoskw .krokk ..w...' if age < .12 else '...s.. ..so.. wkorkw .krokk ..w...' if age < .3 else '..kk.. wkrokw .kokrk ..w...' if age < .5 else '..kk.. wkrkkw .kwrkk ..w...' if age < .7 else B if age < .85 else C
        return rows(-3, 1 - g.count(' '), g)
    return f
def dress(fr, level, t):
    if fr.dir == 'left':
        q = dress(kingkit.at(fr.act, 'right', t), level, t); return seal(Look(*[mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)]), fr)
    d, walk = fr.dir, fr.act == 'walk'; i = fr.i; body, behind, front, glow, ground = {}, {}, {}, {}, {}
    b = (1, 0, -1)[i % 3] if walk else 0; br = b if walk else -(6 <= t % 24 < 17); hb = (0, 1, 0)[i % 3] + (-1 if i % 3 == 2 else 0) if walk else -(9 <= t % 24 < 20); rock = 0; tilt = ((1, 1, 0, -1, -1, 0)[i]) if walk else 0
    F = feet(fr, t); lash = 2 * math.pi * (t / (6 if walk else 24))
    LEN = {1: -1, 2: 2, 3: 3}[level]; tr = jag(level, 2.4 + .5 * level); w1 = {1: 11, 2: 12, 3: 12.3}[level]
    hem = lambda u: tr(u) + .7 * math.sin(u * 4 + lash)
    holes = {1: (), 2: ((.45, -4),), 3: ((-.5, -4), (.35, -2), (.6, -7))}[level]
    tear = lambda u, y: any(abs(u - hu) < .1 and hy - 1.6 <= y <= hy + 1 for hu, hy in holes)
    def burn(o):
        if level < 3: return o
        e = {}; hy = {}
        for x, y in o: hy[x] = max(hy.get(x, -99), y)
        for (x, y), c in o.items():                  # flames climb from the hem, their height by column
            low = sorted(hy.get(x + q, hy[x]) for q in (-1, 0, 1))[1]; hot = 3.2 + 2.6 * math.sin(x * .95 + lash * (1 if walk else 2)) - (low - y)
            if y > -8 and hot > 0: e[x, y] = 's' if hot > 3.1 else 'o' if hot > 1.2 else 'r'
        return {**o, **e}
    if d in ('down', 'up'):
        up = d == 'up'
        for j, (x, y) in enumerate(F):
            g = rows(-7, -4, LEG[level]); g = g if j == 0 else right(g, IRON); body.update(move(g, 0, y))
        tor = half(-1, -11 + br, BACKP if up else CHEST[level], even=True); body.update(move(tor, rock, 0))
        sw = (0, 1, 1, 0, -1, -1)[i] if walk else 0; W0 = {1: -12, 2: -13, 3: -13}[level]
        arm = rows(W0, -6 + br, ARM[level]); body.update(move(arm, 0, -sw)); body.update(move(right(arm, IRON), 0, sw))
        n, y0 = {1: (-13, -14), 2: (-14, -15), 3: (-15, -17)}[level]; pl = rows(n, y0 + br, PAUL[level]); P = {**move(pl, 0, max(0, tilt)), **move(right(pl, IRON), 0, max(0, -tilt))}
        cp = burn(cloth(-11 + b, LEN, lambda k: (-6 - (w1 - 6) * k, 5 + (w1 - 6) * k), 'uwk' if up else 'wwk', t, fr, 3.6, 1.4, hem, tear=tear if up else None, light=.7))
        if up: front.update(rim(cp))
        else: behind.update(rim(cp))
        front.update(P); h = half(-1, {1: -23, 2: -24, 3: -27}[level] + hb, HELM[level], even=True)
        if up:                                       # the back of the helm: ribs of iron, no slit
            y1 = -15 + hb if level < 3 else -17 + hb
            h = {(x, y): ('k' if c == 'k' and (x in (min(a for a, q in h if q == y), max(a for a, q in h if q == y)) or y >= -10 + hb) else 'y' if x == -5 and y < y1 + 4 else 'b' if x < -2 and x % 3 else 'n' if x % 3 else 'k') if y >= y1 - 1 else c for (x, y), c in h.items()}
        front.update(move(h, rock, 0)); slit = {p: c for p, c in move(h, rock, 0).items() if c in 'rosW' and p[1] > -18 + hb} if not up else {}
    else:
        (nx, nl), (fx, fl) = F; g = rows(-3, -4, LEG[level]); fx -= 1; nx += 1; body.update(move(tone(g, IRON), fx, fl)); body.update(move(g, nx, nl))
        lean = 1 if walk else 0; body.update(rows(-6 + lean, -10 + br, SIDEB[level]))
        back = {1: 5, 2: 8, 3: 10}[level] + walk * 2
        cp = burn(cloth(-12, LEN - walk, lambda k: (-6 - back * k ** 1.2, 0 - 3.5 * k), 'uwk', t, fr, 2.2, 1.1, hem, tear=tear, light=.5)); front.update(rim(cp))
        sx = round(2 * math.sin(2 * math.pi * i / 6)) if walk else 0; a = rows(-3 + lean, -6 + br, ARM[level]); front.update({(x - round(sx * (y + 6 - br) / 4), y): c for (x, y), c in a.items()})
        n, y0 = {1: (-8, -13), 2: (-8, -15), 3: (-9, -16)}[level]; sp = rows(n + lean, y0 + br + max(0, tilt), SPAUL[level])
        h = rows(-7 + lean, {1: -23, 2: -24, 3: -27}[level] + hb, SIDEHELM[level]); front.update(h); front.update(sp); slit = {p: c for p, c in h.items() if c in 'rosW' and p[1] > -18 + hb and p not in sp}
    pulse = math.sin(2 * math.pi * t / 12)           # the slit breathes: hotter, then dull
    if slit: front.update({p: {'r': 'o', 'o': 's', 's': 'W', 'W': 'W'}[c] if pulse > .5 else {'o': 'r', 's': 'o', 'r': 'r', 'W': 's'}[c] if pulse < -.6 else c for p, c in slit.items() if p in front})
    side = d == 'right'
    ground = prints(fr, t, mark(level), 3, {1: 10, 2: 12, 3: 14}[level], 4)
    if level == 2: glow.update(motes(t, SPARK, [(-17, -2, 0), (14, -4, 9), (-15, 1, 16)] if not side else [(-18, -1, 0), (-15, -6, 9), (-17, 1, 16)], 9, 1., -.5 * side))
    if level == 3:
        glow.update(motes(t, FIRE, [(-18, -2, 0), (15, -3, 5), (-17, -6, 10), (16, 0, 15), (-18, 1, 20)] if not side else [(-20, -1, 0), (-15, -8, 5), (-21, -2, 10), (-13, -10, 15), (-19, 0, 20)], 10, 1.2, -.7 * side))
        if side: glow.update(motes(t, ('s. oo .r', 'so. .or', 'o.. .r.'), [(6, -18, 2), (6, -18, 10), (6, -18, 18)], 6, 1.1, -.9))
        elif d == 'down': glow.update(motes(t, ('s. oo .r', 'so. .or', 'o.. .r.'), [(4, -18, 2), (-6, -18, 10), (3, -18, 18)], 6, 1.1, .5))
    cl = {p for p, c in front.items() if c in 'uw'} | set(slit); body = iron(body, side); front = {p: (front[p] if p in cl else c) for p, c in iron(front, side).items()}
    return seal(Look(body, behind, front, glow, ground), fr)
