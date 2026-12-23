# page2.py: the second page: only what is still open after the first answer (scratch/mobs/2026-12-23-picked-mobs-2.txt)
from page import *
import again as Z
OLD = C.shadow; OUTS = '/home/can/Documents/rpg/agent/scratch/mobs/2026-12-23-picked-mobs-2.txt'
def wheel(name, shape, body):                   # page.py circling, with any shadow and any bird
    old = C.shadow; C.shadow = lambda kind, up: shape(up)
    r = circling(name, body); C.shadow = old; return r
STEPS2 = [
 ('Vulture, more rotten', 'Your pick a, further gone. Left as you saw it, then two steps of rot.', [('before', C.vul_a()), ('coat torn, neck to the bone', Z.vul_r1()), ('breast open, one wing only bones', Z.vul_r2())]),
 None,
 ('Skeleton with the shield', 'The hunched one takes the shield of the knight; the falchion goes behind him to make room.', [('before', B.skel_a()), ('after', Z.skel_s())]),
 ('Monster in the business suit', 'Three new monsters. He throws poison out of the case and breathes only in his own cloud.', [('pitcher plant, its throat full of poison', Z.suit_f()), ('nobody in the suit, the case lives', Z.suit_g()), ('angler from the deep', Z.suit_h())]),
 ('Cursed swordsman', 'A mob of his own beside the four armed mecha. Hat, stance and low blade kept. What is his curse?', [('the blade has eaten his arm', Z.cur_a()), ('nobody left, paper seals hold it', Z.cur_b()), ('killed often, never allowed to fall', Z.cur_c())]),
 ('Ogre, arms and club', 'Look at the arms, the hands and the fist on the club. Head and body are the same px.', [('before', H.ogre()), ('after', Z.ogre2())]),
]
if __name__ == '__main__':
    t = ['title Picked mobs, second round: six looks', '']
    for i, e in enumerate(STEPS2):
        if e is None: t += ['step Vulture shadow, smaller', 'look The same three birds circle; the shadow has half the span.', 'pane before | ' + wheel('before', lambda u: OLD('a', u), C.vul_a()), 'pane after | ' + wheel('after', Z.shade, Z.vul_r1()), '']; continue
        name, look, sets = e; t += [f'step {name}', f'look {look}'] + [f'pane {l} | ' + pane(f'r{i + 1}{"abcd"[j]}', [f]) for j, (l, f) in enumerate(sets)] + ['']
    open(OUTS, 'w').write('\n'.join(t))
