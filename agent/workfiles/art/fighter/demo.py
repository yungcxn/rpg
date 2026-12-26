# demo.py: the stage and the puppet tried out: walk, jab, cross, roundhouse, spinning back kick, uppercut, axe, sweep, dash, handstand
from scene import *
def combo(level):
    c = Stage(); me = Him(c, 40, 66, level); a = Foe(c, 92, 66); b = Foe(c, 128, 66, big=True)
    def go():
        yield from me.stand(12); keys.stick(1); yield from me.go(26); keys.stick(); keys.say('jab, cross, round, back')
        for w, p, sm, dx in ((P['wind'], P['jab'], 'f', 2), (P['guard'], P['cross'], 'n', 5), (P['wind'], P['round'], 'N', 4), (P['guard'].but(view='left'), P['back'], 'F', 4)):
            keys.tap('light'); yield from me.play(Key(w, 5), Key(p, 3, dx, 'snap', sm)); x, y, u = me.at(me.man().handat['nf'.index(sm)] if sm in 'nf' else me.man().footat['NF'.index(sm)])
            for f in ahead(c, 30): f.hit(1.6, 0, 1.4, 16); star(c, x + 4, y, u, .8)
            c.stop = 2; yield from me.play(Key(p, 5))
        keys.tap('heavy'); keys.say('uppercut'); yield from me.play(Key(P['crouch'], 8), Key(P['upper'], 4, 10, 'snap', 'n', lift=14))
        for f in ahead(c, 26): f.hit(1, 0, 4.4, 30, spin=14, size=2); star(c, f.x, f.y, 20, 1.3, -80)
        c.stop = 3; yield from me.play(Key(P['upper'], 6, 2, lift=22), Key(P['axe'], 6, 8, lift=16), Key(P['stamp'].but(feet=((14, -2), (-4, 0)), lean=.3), 3, 4, 'into', 'N', lift=0)); c.thud(me.x + 12, me.y, 1.2); c.jolt = 4
        for f in ahead(c, 34): f.hit(1.5, 0, 0, 20, size=2)
        yield from me.play(Key(P['stamp'].but(feet=((14, 0), (-4, 0)), lean=.3), 8)); yield from me.settle(); yield from me.dash(-40)
        yield from me.play(Key(P['low'], 5), Key(P['sweep'], 4, 4, 'snap', 'N'), Key(P['sweep'], 5), Key(P['hands'].but(roll=90), 4), Key(P['hands'], 4), Key(P['hands'], 10), Key(P['hands'].but(roll=300), 5), Key(P['guard'].but(roll=360), 4)); yield from me.settle()
    return c.film(go(), n=230)
SCENES = dict(combo=combo); LEVELS = dict(combo=(1, 3))
