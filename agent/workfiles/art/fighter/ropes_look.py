# ropes_look.py: the look clip of The Ropes: he stands with his posts, walks, runs, slips, stands; what is round him at each level
from ropes_play import *
def air(c, me):                                      # chaff, rust and torn thread, drops of the hot iron that climb: always round him
    def d(sc, t):
        if me.hidden: return
        L = me.level; q = {}
        for i in range((3, 4, 5)[L - 1]):
            life = 34; k = (t * (1 if L < 3 else 1.4) + i * 47) % life / life; x = -17 + (i * 29 % 31) - me.vx * k * 3 + math.sin(k * 7 + i) * 2; y = -30 + 28 * k if L < 3 else -10 - 24 * k
            a = {1: ((0, 0, 's'), (1, 0, 's'), (2, 1, 'u')), 2: ((0, 0, 'r'), (1, 0, 'r'), (0, 1, 'w'), (1, 1, 'r'), (0, 2, 'r')) if i % 2 else ((0, 0, 'W'), (1, 0, 'y'), (1, 1, 'b')), 3: ((0, 0, 's'), (0, 1, 'o'), (0, 2, 'r')) if i % 2 else ((0, 0, 'o'), (0, 1, 'r'))}[L]
            q.update({(round(x) + u, round(y) + v): p for u, v, p in a})
        sc.put(Cell(q, True), me.x, me.y, lift=me.lift, shadow=False, z=-.6)
    c.each.append(d)
def look(level):
    c = Stage(); me = Roper(c, 50, 78, level); air(c, me)
    def g():
        keys.say({1: 'two stakes on his back, hemp round his arms', 2: 'three tarred beams, a chain, red rags', 3: 'four crooked irons, still hot at the tips'}[level]); yield from me.stand(26)
        keys.stick(1); keys.say('he walks'); yield from me.go(40); keys.say('he runs'); yield from me.go(46, 3.4, True); keys.stick(); yield from me.settle(4)
        keys.stick(-1); keys.say('he slips back, his eyes ahead'); yield from me.dash(-44, 8); keys.stick(-1); yield from me.dash(-42, 8); keys.stick(); me.x = 50; keys.say('the open hand: come here')
    return film(c, g(), 22, 120)
