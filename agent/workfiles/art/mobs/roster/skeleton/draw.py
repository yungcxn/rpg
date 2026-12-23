from bits import *
FRONT = '''
...WWWssu..
..WWsssskuu
.WWssssskuu
.Wsssssskuu
.sskkskkkuu
.skkkskkkku
.skrkskrkku
.sskksskkuu
..sskkssuu.
..uWkWkWku.
..usWsWsuu.
...uuuuuu..'''
SIDE = '''
...WWWssss..
..WWssssskuu
.WWsssssskuu
.Wssssssskuu
.ssssssskkkk
.sssuusskkkk
.sssuuuskkrk
.usssuuuskkk
..uuuuusssuk
....uukWkWkW
.....uusWsWs
......uuuuu.'''
BACK = '''
...WWWssss..
..WWssssskuu
.WWsssssskuu
.Wssssssksuu
.sssssskksuu
.sssssssskuu
.sssssssssuu
.ussssssssuu
..usssssuuu.
...uuuuuuu..'''
RIBS = '''
.WWsssWsssu.
.kkkkkWkkkkk
.WWsskWksssu
.kkkkkWkkkkk
..WsskWkssu.
..kkkkskkkk.
...kkkskkk..'''
RIBS_R = '''
.sWWssss
.skkkkkW
.sWssssW
.skkkkkW
.sWsssWu
.skkkkk.
.ss.....'''
RIBS_U = '''
WWsssWsssuu
.sssuWussu.
.kkkkWkkkk.
.WsssWsssu.
.kkkkWkkkk.
.WsssWssuu.
...kkskk...'''
RAG = '''
wrrwwwwwwn
wrwwwwwwnn
.wwwwwwwnn
.ww.wwwnn.
.w...wwn..'''
def sword(p, x, y, turn, edge=True, k=1):                       # the grip at x, y; turn 0 points right; broken, rusty, broad
    p.shape('uuu', (-3, -1), (1, -1), (1, 1), (-3, 1), at=(x, y), turn=turn, edge=edge)
    p.shape('uyW', (2, -2.2), (13 * k, -2.2), (17 * k, 0), (14 * k, .6), (13 * k, 2.2), (2, 2.2), at=(x, y), turn=turn, d=2, edge=edge)
    a = math.radians(turn); at = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
    p.mark(poly((5, -.5), (8, -1), (9, 2.4), (5, 2.4), at=(x, y), turn=turn), 'u')
    p.mark(poly((11, -.8), (14, -1), (14, 2), (12, 1.6), at=(x, y), turn=turn), 'u')
    return p.shape('nnb', (1, -3), (3, -3), (3, 3), (1, 3), at=(x, y), turn=turn, d=1)
def leg(p, hx, hy, kx, ky, fx, fy, toe=2, side=1):         # hip, knee, foot
    p.bone((hx, hy), (kx, ky)); p.bone((kx, ky), (fx, fy)); 
    return p.art('Wss' if side > 0 else 'ssW', fx if side > 0 else fx - 1, fy)
def arm(p, sx, sy, ex, ey, hx, hy): p.bone((sx, sy), (ex, ey)); p.bone((ex, ey), (hx, hy)); return p.art('Ws\nss', hx, hy)
def front(step, head=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0)
    leg(p, -3, -6, -4, -3 + a // 2, -4, a, side=-1); leg(p, 2, -6, 3, -3 + b // 2, 3, b)
    p.art(RAG, -5, -8); p.art(RIBS, -6, -14)
    p.bone((-7, -13), (-8, -9)); p.bone((-8, -9), (-6, -5)); p.art('Ws\nss', -6, -5)
    sword(p, 9, -7, -62 if step == 1 else -74); p.bone((6, -13), (8, -9)); p.bone((8, -9), (9, -7)); p.art('Ws\nss', 8, -8)
    return p.art(FRONT, -7, -25 + head)
def side(step, head=0):
    p = P()
    if step == 1: leg(p, 0, -6, 2, -4, 4, 0); leg(p, -1, -6, -2, -3, -4, 0)
    else: leg(p, 0, -6, 2, -3, 0, -1); leg(p, -1, -6, 0, -3, 0, 0)
    p.bone((3, -12), (5, -9)); p.bone((5, -9), (7, -10))
    p.art(RIBS_R, -4, -14); p.art('wrrwwwn\nwrwwwnn\n.wwwwnn\n.w.wwn.', -4, -8)
    sword(p, 1 if step == 1 else 3, -6, 10 if step == 1 else 18); p.bone((-1, -12), (-3, -8)); p.bone((-3, -8), (-1 if step == 1 else 1, -6)); p.art('Ws\nss', -1 if step == 1 else 1, -6)
    return p.art(SIDE, -5, -25 + head)
def back(step, head=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0)
    leg(p, -3, -6, -4, -3 + a // 2, -4, a, side=-1); leg(p, 2, -6, 3, -3 + b // 2, 3, b)
    sword(p, -8, -7, -80 if step == 1 else -92)
    p.art(RAG, -5, -8); p.art(RIBS_U, -5, -14)
    p.bone((-7, -13), (-8, -9)); p.bone((-8, -9), (-8, -7)); p.art('Ws\nss', -9, -8)
    p.bone((6, -13), (7, -9)); p.bone((7, -9), (5, -5))
    return p.art(BACK, -6, -23 + head)
def wind_r():
    p = P(); leg(p, 1, -6, 5, -5, 5, -1); leg(p, -2, -6, -3, -3, -6, 0)
    sword(p, -11, -16, 204); p.art(RIBS_R, -6, -14); p.art('wrrwwwn\nwrwwwnn\n.wwwwnn\nww.wwn.', -5, -8)
    p.bone((2, -12), (6, -13)); p.art(SIDE, -6, -24)
    p.bone((-5, -12), (-9, -10)); p.bone((-9, -10), (-11, -15)); return p.art('WWs\nsss', -12, -17)
def hit_r():
    p = P(); leg(p, 1, -5, 7, -4, 8, 0); leg(p, -4, -5, -7, -2, -11, 0)
    p.art('.wrrwwwwn\nwrwwwwnn.\nwwwwwn...\nw.ww.....', -7, -7); p.art(RIBS_R, -2, -13)
    p.bone((-2, -12), (-7, -10)); p.bone((-7, -10), (-9, -13))
    p.art(SIDE, 1, -22); sword(p, 13, -4, 14); p.bone((3, -11), (6, -7)); p.bone((6, -7), (12, -5)); return p.art('WWs\nsss', 12, -6)
def wind_d():
    p = P(); leg(p, -3, -6, -6, -4, -6, -1, side=-1); leg(p, 2, -6, 5, -4, 5, 0)
    p.art(RAG, -5, -8); p.art(RIBS, -6, -14); sword(p, 1, -26, -12); p.art(FRONT, -7, -24)
    p.bone((-7, -13), (-9, -18)); p.bone((-9, -18), (-3, -26)); p.bone((6, -13), (9, -18)); p.bone((9, -18), (1, -26)); return p.art('WWWs\nssss', -3, -27)
def hit_d():
    p = P(); leg(p, -3, -6, -7, -5, -8, -3, side=-1); leg(p, 2, -6, 7, -4, 8, -2)
    p.art(RAG, -5, -8); p.art(RIBS, -6, -13); p.art(FRONT, -7, -22)
    sword(p, 0, -4, 84, k=.8); p.bone((-7, -11), (-8, -7)); p.bone((-8, -7), (-2, -4)); p.bone((6, -11), (7, -7)); p.bone((7, -7), (1, -4)); return p.art('WWWs\nssss', -2, -6)
def wind_u():
    p = P(); leg(p, -3, -6, -6, -4, -6, 0, side=-1); leg(p, 2, -6, 5, -4, 5, -1)
    sword(p, -1, -25, 190); p.art(RAG, -5, -8); p.art(RIBS_U, -5, -14); p.art(BACK, -7, -23)
    p.bone((-7, -13), (-9, -18)); p.bone((-9, -18), (-3, -25)); p.bone((6, -13), (9, -18)); p.bone((9, -18), (1, -25)); return p.art('WWWs\nssss', -3, -26)
def hit_u():
    p = P(); sword(p, 1, -22, -84); leg(p, -3, -6, -7, -3, -8, 0, side=-1); leg(p, 2, -6, 6, -4, 8, 0)
    p.art(BACK, -7, -25); p.bone((-6, -13), (-8, -17)); p.bone((-8, -17), (-1, -21)) if False else None
    p.art(RAG, -5, -8); p.art(RIBS_U, -5, -14); p.bone((6, -13), (9, -18)); p.bone((9, -18), (3, -24)); p.bone((-6, -13), (-9, -10)); return p.art('WWs\nsss', 0, -24)
def heap():
    p = P(); sword(p, -9, -3, 172)
    for a, b in (((-10, -1), (-3, -3)), ((4, -1), (12, -2)), ((-6, -5), (2, -4)), ((3, -6), (10, -4)), ((-2, -1), (6, 0))): p.bone(a, b)
    p.art('.wrrwwwww.\nwrwwwwwwnn\nwwwwwwnnn.', -7, -3)
    p.art('.WWsss..\nWkkkkks.\nWkWsskss\n.kWkkks.', 3, -8)
    return p.art(FRONT, -5, -14)
def dead():
    p = P(); sword(p, 14, 1, 176, k=.8)
    p.art('.WWsss..\nWkkkkks.\nWkWsskss\n.kWkkks.', 5, -9); p.art('.wrrwwwww.\nwrwwwwwwnn\nwwwwwwnnn.', -4, -5)
    p.bone((14, -7), (20, -9)); p.bone((16, -2), (22, 0)); p.bone((2, 3), (9, 4)); p.bone((-3, -10), (2, -8))
    half = FRONT.replace('r', 'k').strip('\n').split('\n')
    p.art('\n'.join(r[:6] for r in half[:11]), -17, -8)
    return p.art('\n'.join(r[6:] for r in half[2:11]), -7, -5)
if __name__ == '__main__':
    write(__file__, 'skeleton: s bone, W its light, u its shade, a wine rag, a rusty broad sword', {
        'walk1_d': front(1), 'walk2_d': front(2, 1), 'wind_d': wind_d(), 'hit_d': hit_d(), 'walk1_r': side(1), 'walk2_r': side(2, 1), 'wind_r': wind_r(), 'hit_r': hit_r(),
        'walk1_u': back(1), 'walk2_u': back(2, 1), 'wind_u': wind_u(), 'hit_u': hit_u(), 'heap': heap(), 'dead': dead()})
