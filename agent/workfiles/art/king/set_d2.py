# set_d2.py: set_d mended (the user 2026-12-30: "his head from the front not so fat"): from the front hair at the temples, slim cheek guards, the crown 15 wide. the gilded knight: plate, a long blue cape from both pauldrons, the crown on an open helm. steel turns to gold: level 1 plain, 2 edged in gold, 3 gold
from parts_c import *
NAME = 'the gilded knight, mended'
LINE = 'A king who rides in front: full plate, a long blue cape from both shoulders, the crown forged onto an open helm. The steel turns to gold.'
LEVELS = ('plain steel, a blue cape to the calves', 'gold on every edge, two plates a shoulder, the cape reaches the ground, light runs over the steel', 'all gold with great flared shoulder plates, a sapphire crown, a streaming cape that glitters, the grass lit at his feet')
D1 = '''.k......k......k.
kWk....kWk....kok
kWsk..kWssk..ksok
kWsskkWsssskkssok
kssbsssybsssobouk
.kWssssssssooouk.
..kkkkkkkkkkkkk..'''
D2 = '''........k........
.k.....kWk.....k.
kWk..k.kyk.k..kok
kWk.kWkWyskok.kok
kWskkWkWbskskksok
kWssWsssnsossoouk
ksrssWssssssorouk
.kWssssssssooouk.
..kkkkkkkkkkkkk..'''
D3 = '''........k........
kk.....kWk.....kk
kWk...kWWsk...kok
kWWk.kkWyskk.kssk
.kWskWkWbskWkWsk.
.kWsWWkybnkWssok.
.kWssWsybnssoouk.
.ksbssssnssssbok.
.kWsssssssssoouk.
..kkkkkkkkkkkkk..'''
FRONT = {1: '''.k.....k.....k.
kWk...kWk...kok
kWsk.kWssk.ksok
kWsskWsssskssok
kssbssybsssbouk
.kWsssssssoouk.
..kkkkkkkkkkk..''', 2: '''.......k.......
.k....kWk....k.
kWk.k.kyk.k.kok
kWkkWkWyskokkok
kWsskWWbsskssok
kWsWsssnsosoouk
ksrsWssssssoruk
.kWsssssssoouk.
..kkkkkkkkkkk..''', 3: '''.......k.......
kk....kWk....kk
kWk..kWWsk..kok
kWWk.kWysk.kssk
.kWskWWbskWWsk.
.kWsWkybnkWsok.
.kWsWsybnssouk.
.ksbsssnsssbok.
.kWsssssssoouk.
..kkkkkkkkkkk..'''}
BK = {1: D1.replace('yb', 'ss'), 2: D2.replace('kyk', 'ksk').replace('Wys', 'Wss').replace('Wbs', 'Wss').replace('n', 's'), 3: D3.replace('Wys', 'Wss').replace('Wbs', 'Wss').replace('ybn', 'sso').replace('n', 's')}
# steel letters W y b n; at 3 they are turned to gold
TOGOLD = {'W': 'W', 'y': 's', 'b': 'o', 'n': 'u'}
TORSO = {1: 'kWWWW kWWWW kWWyW kWyyW kyyyy kkkkk kWykn',
         2: 'ksssW kWWWW kWWyW kWyys kbbso kkkkk ksykn',
         3: 'kbWWb kWWWb kWyyn kyyyW kbbyy kkkkk kWykn'}
PAUL = {1: '.kkkk. kWWWyk kWWyyk kyyybk .kkkk.', 2: '.kkkkk. kWWWWyk kWWyybk ksssook kWyybk. ksssok. .kkkk..', 3: 'kk..... kWkkkk. kWWWyyk kyyybbk kWWyybk kybbbnk .kWybk. ..kkk..'}
ARM = {1: 'kWyk kyyk kWbk kyyk .kk.', 2: 'kWyk kyyk ksok kWyk .kk.', 3: 'kWyk kyyk kWbk kyyk .kk.'}
LEG = {1: 'kWyk kWyk kybk kyybk'.replace('kyybk', 'kWyk') + ' .kk.', 2: 'kWyk kWyk ksok kWyk .kk.', 3: 'kWyk kWyk kybk kWyk .kk.'}
SIDE = {1: '.kkkkkk. kbyWWWyk kbyWWyyk kbyyWyyk .kyyyyk. .kkkkkk. kbyWyybk', 2: '.ksssok. kbyWWyyk kbyyWyyk kbbyyyyk .koooyk. .kkkkkk. ksssosok', 3: '.kkkkkk. kbyWWyyk kbyyWyyk kbbyyyyk .kbyyyk. .kkkkkk. kbyWyybk'}
SPAUL = {1: '.kkkkk. kWWWyyk kWWyybk kyyybbk .kkkkk.', 2: '..kkkk.. .kWWWWk. kWWWyybk ksssoook .kWyybk. .kssook. ..kkkk..', 3: 'kk...... kWkkkkk. kWWWWyyk kyyyybbk kWWyyybk kyybbbnk .kWyybk. ..kkkk..'}
SLEG = {1: 'kWyk. kWyk. kybk. kyyyk .kkk.', 2: 'kWyk. kWyk. ksok. kyyyk .kkk.', 3: 'kWyk. kWyk. kybk. kyyyk .kkk.'}
def crown(level, d, b): g = FRONT[level] if d == 'down' else BK[level]; r = g.split(); return rows(-8 if d == 'down' else -9, -16 - len(r) + b, g)
MILD = {'W': 'y', 'y': 'y', 's': 'o', 'o': 'u'}
def right(px, m=DARK): return {(-1 - x, y): m.get(c, c) for (x, y), c in px.items()}
def dress(fr, level, t):
    if fr.dir == 'left':
        q = dress(kingkit.at(fr.act, 'right', t), level, t); m = Look(*[mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)])
        for p, c in headpx(fr).items():
            if c in 'oeW' and p[1] > -16 + fr.bob and p[0] < 1: m.body[p] = c
        return seal(m, fr)
    b, d, walk = fr.bob, fr.dir, fr.act == 'walk'; br = 0 if walk else -((t // 4) % 2); G = level == 3
    met = lambda px: tone(px, TOGOLD) if G else px; body, behind, front, glow, ground = {}, {}, {}, {}, {}
    CT = 'ybn' if G else 'bbn'
    def hemmed(o):                                   # a gold edge on the cape
        if level == 1: return o
        e = {}
        for (x, y), c in o.items():
            if y > -6 and (x, y + 1) not in o: e[x, y] = 's' if c != 'n' else 'o'
            elif G and y > -6 and (x, y + 2) not in o: e[x, y] = 'W' if c == 'y' else 'o'
        return {**o, **e}
    L = {1: -1, 2: 0, 3: 2}[level]; w1 = {1: 7.5, 2: 9.5, 3: 10.4}[level]; wav = lambda u: .9 * math.sin(u * 5 + 2 * math.pi * (t / (6 if walk else 24)))
    F = feet(fr, t)
    if d in ('down', 'up'):
        up = d == 'up'
        for i, (x, y) in enumerate(F):
            g = met(rows(0, 0, LEG[level])); g = g if i == 0 else tone(g, {'W': 'y', 'y': 'b', 'b': 'n'} if not G else {'W': 's', 's': 'o', 'o': 'u'}); body.update(move(g, (-4, 0)[i], y - 3))
        sw = (0, 1, 1, 0, -1, -1)[fr.i] if walk else 0
        arm = met(rows(-9, -6 + b + br, ARM[level])); body.update(move(arm, 0, -sw)); body.update(move(right(arm, DARK if G else MILD), 0, sw))
        if not up: body.update(met(half(-1, -10 + b + br, TORSO[level], even=True)))
        if G and not up: body.update(rows(-5, -10 + b + br, 'kbyybbbbnk'))
        n = {1: -9, 2: -10, 3: -10}[level]; p0 = {1: -10, 2: -11, 3: -12}[level]; pl = rows(n, p0 + b + br, PAUL[level]); front.update(met(pl)); front.update(met(right(pl, DARK if G else MILD)))
        cp = hemmed(cloth(-9 + b, L, lambda k: (-5 - (w1 - 5) * k, 4 + (w1 - 5) * k), CT, t, fr, 3.2, 1.1, wav))
        if up: front = {**rim(cp), **front}; front.update(met(half(-1, -12 + b, 'kkkkkk .kWWyW ..kkkk', even=True)))
        else: behind = rim(tone(cp, {'y': 'b', 'b': 'n'}))
        hd = headpx(fr)
        if up: helm = half(-1, -21 + b, '...kkkk .kkWWWW kWWWyyW kWWyyyW kWyyyyW kWyyyyW kyyyyby kyyybby .kybbbb ..kkkkk', even=True); helm = {(x, y): 'k' if y == -15 + b else c for (x, y), c in helm.items() if y <= -15 + b}     # his nape under the rim
        else: helm = {**rows(-7, -14 + b, '.k kW kW ky .kyk'), **right(rows(-7, -14 + b, '.k kW kW ky .kyk'), {**DARK, 'k': 'k'})}
        if level == 2 and not up: helm.update({(-6, -13 + b): 's', (5, -13 + b): 'o'})
        body.update(hd); keep = {p for p, c in hd.items() if fr.part[p] == 'face' and c != 'k'}; body.update({p: c for p, c in met(helm).items() if p not in keep})
    else:
        lift = walk * 2; (nx, nl), (fx, fl) = F
        body.update(move(tone(met(rows(-2, -3, SLEG[level])), {'W': 'y', 'y': 'b', 'b': 'n', 's': 'o', 'o': 'u'}), fx, fl)); body.update(move(met(rows(-2, -3, SLEG[level])), nx, nl))
        body.update(met(rows(-5, -10 + b + br, SIDE[level])))
        back = {1: 4, 2: 7.5, 3: 10}[level] + lift
        cp = hemmed(cloth(-10 + b, L - walk * (level > 1), lambda k: (-6 - back * k ** 1.3, 0 - 3.5 * k), CT, t, fr, 1.9, 1.3 + .3 * level, wav)); front.update(rim(cp))
        sx = round(1.6 * math.sin(2 * math.pi * fr.i / 6)) if walk else 0; a = rows(-3, -6 + b + br, ARM[level]); a = {(x - round(sx * (y + 6 - b) / 3), y): c for (x, y), c in a.items()}; front.update(met(a))
        n = {1: -5, 2: -6, 3: -6}[level]; p0 = {1: -10, 2: -11, 3: -12}[level]; front.update(met(rows(n, p0 + b + br, SPAUL[level])))
        hd = headpx(fr); body.update(hd)
        helm = rows(-8, -21 + b, '...kkkkkkkk... .kkWWWWyyykk.. kWWWyyyyyyybk. kWWyyyyyyyybk. kWyyyyyyyybbk. kWyyyyykk..... kWyyyybk...... kyyyybyk...... kyyyybyk...... .kyybbyyk..... .kkybbyyk..... ..kkkkkk......')
        helm = {(x, y): 'k' if x < -3 and y == -14 + b else c for (x, y), c in helm.items() if not (x < -3 and y > -14 + b)}; body.update(met(helm))
        if level == 2: body.update(rows(-2, -16 + b, 's s s o o'.replace(' ', '\n')))
    c = crown(level, d, b); front.update(c)
    if level > 1:
        metal = {p: q for p, q in {**body, **front}.items() if q in ('yb' if not G else 'so') and p not in headpx(fr) and (p[1] < -3 and p not in cp or p in c)}
        glow.update(glint(metal, t, 0, 'ybso', 'W', 1. if not G else 1.5, .8, speed=2.6))
    if G:
        S = ('.W. sWs oso .o.', '.W. ss. .o.', 's. so', 'o. .u'); side = d == 'right'
        glow.update(motes(t, S, [(-15, 1, 0), (13, -1, 6), (-13, -5, 12), (14, 2, 18)] if not side else [(-18, 0, 0), (-15, -6, 6), (-20, -2, 12), (-14, 2, 18)], 10, .7, -.4 * side * (1 + walk)))
        ground = litgrass(t, [(-16, 2), (13, 1), (-11, 6), (9, 6), (-2, 7), (14, -4)] if not side else [(-18, 5), (6, 1), (-9, 7), (1, 5), (9, -2)])
    return seal(Look(body, behind, front, glow, ground), fr)
