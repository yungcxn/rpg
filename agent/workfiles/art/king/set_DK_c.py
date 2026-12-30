# set_DK_c.py: the buried king: long dead, a bare skull, a crown of bones, the fleece rotten black, ribs; earth falls off him. bones and colours of the flayed horse he will ride
from parts_c import *
NAME = 'the buried king'
LINE = 'A king dead for ages who climbed out of his barrow: a bare skull under a crown of bones, ribs, a rotten black fleece, the grave still falling off him.'
LEVELS = ('bare skull and ribs, a crown of finger bones, a rotten fur collar, crumbs of earth', 'a crown of bent ribs, a dead mane, the fur hangs in long strips with raw red edges, the jaw hangs open', 'a tall crown of ribs and spine, eyes that burn, his bare spine and ribs break out of the fur, the ground tears open where he goes')
BONE = {'W': 's', 's': 'u', 'u': 'w', 'r': 'w', 'k': 'k', 'n': 'k', 'p': 'n', 'w': 'k'}
CR = {1: '........k .kk....kW kWsk.k.kW kWk.kWkkW kWWkkWkkW .kWskWWkW .kuWsuWsW .ksuuuuuu ..kkwwwww ....kkkkk',
      2: '..kk..... .kWk....k kWk..k.kW kWk.kWkkW kWWkkWkkW .kWWkWWkW .kWWsuWuW .kuWWsWWs .krsurssu ..kkwwwww ....kkkkk',
      3: '.........k ..kk....kW .kWk...kWW kWk..k.ksu kWk.kWk.kW kWk.kWkkWW kWWkkWkksu .kWWkWWkWW .kWWWuWusu ..kuWWsWWW ..krsurssu ...kwwwwww .....kkkkk'}
SKULL = '..kkkkk .kWWWWW .kWWWWW .kWWWWW ksWWWWW kWkkkkW kWkiekW ksWkkWk .ksWWsk .kkWWWW ..ksWkW'
JAW = '..kkkkk ..kWkWk ..ksWWs ...kkkk'
def bhalf(y0, g, near=2): return {(x, y): (c if x < near else BONE.get(c, c)) for (x, y), c in half(-1, y0, g, {}, even=True).items()}     # bone: pale over the middle, sand and brown on the far side
SBACK = '..kkkkk .kWWWWs .kWWsss .kWssss kWWssks kWsskss kWsssks kssssss .ksssuu .kkuuuu ..kkkkk'
SSIDE = '..kkkkkkk.... .kWWWWWWWk... kWWWWWWWWk... kWWWWWWWWWk.. kWWWWsskkkk.. ksWWsskkkkWk. kssssskkiekk. .ksssusWksWk. .kkuuskWskk.. ..kkuuksWsWk.'
SJAW = '....kkkkkkkk. ....ksuWsWk.. .....kkkkk...'
RIBS = 'kkkksW ksWWsW kskkkW ksWWsW .kkkkW .ksssW ..kkkk .ksWsk .kkkkk'
SRIBS = 'kkkkkkk. kuWWWsk. kukkkWk. ksWWWsk. kukkkkk. .ksWWk.. .kkkkk.. .kWssk.. .kkkkk..'
LEG = 'kWk. kWk. ksk. kWsk kkkk'
ARM = {1: 'kWk ksk kkk kWk kWsk kWkk .k..', 2: '.kWk .ksk .kkk .kWk kWsk kWkk .k..', 3: '.kWk. .ksk. .kkk. .kWk. .kWk. kWsWk ksksk .k.k.'}
SPINE = 'kWsk ksuk kkkk'
ROT = ({'W': 'p', 's': 'n', 'u': 'k'}, {'W': 'n', 's': 'n', 'u': 'k'}, {'W': 'n', 's': 'k', 'u': 'k'})
STRIP = '.WWs. .WWsu .WWsu WWsu. .Wsu. .Wsu. ..su. ..u..'
CLOD = ('.uu. uwwk .kk.', 'uu. wwk .k.', '.u. uwk', 'uw. .k.')
CRUMB = ('uw .k', 'u. wk', 'uw')
MANE = {2: '.pk ppk pnk ppk pnk .pk .pk .nk ..k', 3: '.ppk pppk ppnk pnnk pnkk ppnk .pnk .pnk ..pk ..nk ...k'}
def ground_(level):                                  # the sod his foot tears open
    def f(age, n):
        g = '.uuw. uwkkw .kkw.' if age < .5 else '.u.w. wkkw. ..w..' if age < .8 else '..w.. w..k.'
        if level == 3: g = '.u..u.. uwuuwu. wkkkkww .wkkw..' if age < .25 else '..uuw.. uwkkkw. .wkkww.' if age < .6 else '.u..w.. .wkkw..' if age < .85 else '..w.... .w..k..'
        return rows(-3, 1 - g.count(' '), g)
    return f
def dress(fr, level, t):
    if fr.dir == 'left':
        q = dress(kingkit.at(fr.act, 'right', t), level, t); return seal(Look(*[mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)]), fr)
    d, walk, i = fr.dir, fr.act == 'walk', fr.i; body, behind, front, glow, ground = {}, {}, {}, {}, {}
    b = (0, 1, 1, 0, 0, -1)[i] if walk else (1 if 8 <= t % 24 < 18 else 0); hb = (0, 0, 1, 1, 0, 0)[i] if walk else (1 if 10 <= t % 24 < 20 else 0)      # he limps: one side falls
    gape = (level > 1) + ((t % 12 in (4, 5, 6)) if level > 1 else (t % 24 in (12, 13)))
    F = feet(fr, t); ey = {1: 'r', 2: 'o', 3: 's'}[level] if (t % 12) not in (7, 8) else {1: 'w', 2: 'r', 3: 'o'}[level]
    w1 = {1: 9.6, 2: 10, 3: 10.8}[level]; side = d == 'right'; up = d == 'up'
    def fur(edge, top, bot, amp, jagged=1):
        o = wool(edge, top, bot, t, fr, STRIP, ROT, sx=4, sy=4, amp=amp, jag=jagged, cut=(.3, .9))
        if level > 1:                                # raw flesh along the hem, as on the horse
            hy = {}
            for x, y in o: hy[x] = max(hy.get(x, -99), y)
            for x, y in hy.items():
                if (x // 4) % 3 != 1: o[x, y] = 'r'; o[x, y - 1] = 'r' if x % 4 in (0, 1) else o.get((x, y - 1), 'n')
                if (x // 4) % 3 == 0 and x % 4 == 1: o[x, y - 2] = 'r'
        return o
    cw = 9 if level < 3 else 10; cy = -14 - len(CR[level].split()); cr = bhalf(cy + hb, CR[level])
    if not side:
        for j, (x, y) in enumerate(F):
            g = rows(-4, -3, LEG); g = g if j == 0 else {(-1 - x, y): BONE.get(c, c) for (x, y), c in g.items()}; body.update(move(g, 0, y))
        if not up: body.update(bhalf(-9 + b, RIBS, 1)); body.update({(x, y): 'k' for x in range(-5, 5) for y in range(-8 + b, -2) if (x, y) not in body})
        sw = (0, 1, 1, 0, -1, -1)[i] if walk else 0; a = rows(-9 if level < 3 else -10, -6 + b, ARM[level]); arms = {**move(a, 0, -sw), **{(-1 - x, y + sw): BONE.get(c, c) for (x, y), c in a.items()}}
        if up:
            f = fur(lambda y: (-7 - (w1 - 7) * min(1, max(0, y + 9) / 6), 6 + (w1 - 7) * min(1, max(0, y + 9) / 6)), -11, {1: -7, 2: -3, 3: -1}[level], 1.2)
            body.update(arms); front.update(rim(f))
            if level > 1:                            # his spine stands out of the rotten back
                for k in range(3 if level == 2 else 4): front.update(rows(-2, -8 + b + k * 3 - (level == 3), SPINE))
            if level == 3:
                for k, y in enumerate((-7, -4, -1)):
                    front.update({**rows(-7 + k, y + b, '..kkk .kWWs kWk.. .k...'.replace('.kWWs', 'kWWsk'[:5])), **{(-1 - x, yy): BONE.get(c, c) for (x, yy), c in rows(-7 + k, y + b, '..kkk kWWsk kWk.. .k...').items()}})
            hd = bhalf(-20 + hb, SBACK, 1); front.update({p: c for p, c in hd.items() if p[1] < -9 + hb})
        else:
            back = fur(lambda y: (-w1, w1 - 1), -9, {1: -9, 2: -4, 3: -2}[level], 1.2); behind = rim(back)
            front.update(arms)
            col = wool(lambda y: (-w1 + (level < 3), w1 - 1 - (level < 3)), -10, -10, t, fr, STRIP.rsplit(' ', 3)[0], ROT, sx=4, sy=4, amp=0, cut=(.3, .9)); col = {p: c for p, c in col.items() if not -4 <= p[0] <= 3 or p[1] < -7}
            front.update(rim(move(col, 0, b)))
            sk = bhalf(-20 + hb, SKULL, 3); jw = bhalf(-9 + hb + gape - 1, JAW, 3)
            front.update({(x, y): 'k' for x in range(-4, 4) for y in range(-10 + hb, -8 + hb + gape)}); front.update(jw); front.update(sk)
        if level > 1:
            m = rows(-9 if level == 3 else -8, -16 + hb, MANE[level]); m = move(m, round(.8 * beat(fr, t, 1)) if level == 3 else 0, 0); mm = {**m, **{(-1 - x, y): {'p': 'n', 'n': 'k'}.get(c, c) for (x, y), c in m.items()}}
            if up: mm.update({(x, y + hb): ('p' if (x + (y > -14)) % 3 == 0 else 'n' if x % 3 else 'k') for x in range(-6, 6) for y in range(-17, -11 + (level == 3) * 3 + (x % 3))})
            front.update({p: c for p, c in rim(mm).items() if up or p not in sk or p[0] in (-7, 6)})
        front.update(cr)
    else:
        (nx, nl), (fx, fl) = F; g = rows(-2, -3, LEG); body.update(move(tone(g, BONE), fx, fl)); body.update(move(g, nx, nl))
        body.update(rows(-4, -9 + b, SRIBS)); body.update({(x, y): 'k' for x in range(-3, 2) for y in range(-8 + b, 0) if (x, y) not in body})
        dr = walk * (1 + (i in (1, 2, 3)))
        col = wool(lambda y: (-6, 3), -11, -11, t, fr, STRIP.rsplit(' ', 3)[0], ROT, sx=4, sy=4, amp=0, cut=(.3, .9)); f = move(col, 0, b)
        f.update(fur(lambda y: (-7 - ((w1 - 7) * (1.3 if level < 3 else 1.25) + dr) * min(1.4, max(0, y + 12) / 6), -1 - .3 * max(0, y + 9)), -11, {1: -7, 2: -3, 3: -1}[level], 1.2)); front.update(rim(f))
        if level == 3:
            for k in range(3): front.update(rows(-8 - k, -10 + b + 3 * k, 'kkkk kWsk ksuk kkkk'))
        sx = round(1.6 * math.sin(2 * math.pi * i / 6)) if walk else 0; a = rows(-2, -6 + b, ARM[level]); front.update({(x - round(sx * (y + 6 - b) / 4), y): c for (x, y), c in a.items()})
        X = 1; jw = rows(-6 + X, -10 + hb + gape - 1, SJAW); sk = rows(-6 + X, -20 + hb, SSIDE); front.update({(x, y): 'k' for x in range(-1, 5) for y in range(-10 + hb, -9 + hb + gape)}); front.update(jw); front.update(sk)
        if level > 1:
            m = {**rows(-8, -17 + hb, MANE[level]), **rows(-5, -17 + hb, MANE[level])}; front.update(rim({(x - round((y + 17) / 6 * (1 + (level == 3))), y): c for (x, y), c in m.items()}))
        front.update(move(cr, 1, 0))
    front = {p: (ey if c == 'e' else ('w' if level == 1 else 'r') if c == 'i' else c) for p, c in front.items()}
    # the grave falls off him
    s = [(-8, -8, 0), (6, -9, 8), (-3, -2, 16)] if level == 1 else [(-10, -8, 0), (8, -9, 5), (-6, -3, 10), (9, -4, 15), (-11, -3, 20)]
    if side: s = [(x - 4, y, u) for x, y, u in s if x < 5]
    for x, y, t0 in s:
        a = (t - t0) % N
        if a < 7: glow.update(rows(x - (a // 2 if side and walk else 0), min(-1, round(y + .28 * a * a)), (CRUMB if level < 3 else CLOD)[min(2 + (level == 3), a // 2)]))
    ground = prints(fr, t, ground_(level), 3 if level > 1 else 6, {1: 8, 2: 11, 3: 14}[level], 4)
    if level == 3: ground.update({**rows(-14, 0, '..uu... .uwwu.. uwkkwww .kk.ww.'), **rows(7, 1, '..uu.. uuwwu. .wkkww'), **rows(-4, 4, '.uu.uu. uwwuwwk ..kk.k.')} if not walk else {})
    elif level == 2 and not walk: ground.update({**rows(-12, 1, '.uu. uwwk'), **rows(8, 2, '.u. uwk')})
    return seal(Look(body, behind, front, glow, ground), fr)
