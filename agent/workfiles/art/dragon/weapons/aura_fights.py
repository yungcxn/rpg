"""aura_fights: chapter 1, the big foe (level 2) and the whole set in one fight (level 3), a b c"""
from aura_play import *
import aura_play as play_
def hurt_(D, z, hp): z.hp = hp
def big(kind):
    def go(L):
        x0, z0 = dict(a=(104, (62, 122, 1)), b=(84, (138, 122, 1)), c=(78, (128, 122, 1)))[kind]; c, me, air, F, D = lay(L, kind, x0, 122, (z0,)); z = F[0]; z.hp = 99; come(c, z, n=30)
        def a_():
            strip.say('a big one behind him: he walks on'); yield from me.stand(18); z.speed = 1.5; z.way = lambda: (me.x - 34, 122); strip.stick(1); yield from me.go(38); strip.stick(); strip.say('it treads his cakes: a coat, and a coat, and a coat'); yield from me.turn('left', 1); yield from me.stand(12)
            D.n[id(z)] = 3; strip.say('one bite: three bangs, one over the other'); yield from lit(me, D, 'a'); yield from wait(8); z.way = lambda: (me.x - 36, 122); z.speed = 1.6; strip.say('it stands, and strikes'); yield from me.stand(18); yield from smack(z, me, 1.3); me.struck(1, 1.2); z.held_ = False; z.way = lambda: (me.x - 46, 122)
            strip.say('clay in its face'); yield from fling(me, D, 0); yield from fling(me, D, 1); z.hp = 3; strip.say('held: all of it before his jaws, lit'); yield from out(me, air, 2, 12)
        def b_():
            strip.say('it wades into the tide'); yield from me.stand(24); to(me, z, 34, 122, 1.2); yield from me.stand(14); yield from roll(me, D, 0); strip.say('he shakes: the tide pulls at its legs'); yield from third(me, D, 'b'); c.go(smack(z, me)); yield from wait(6); me.struck(-1); z.held_ = False; to(me, z, 36, 122, .8)
            strip.say('held: the tide is drawn in under him'); yield from shut(me, 'b', 2, 13); strip.say('let go: the surf shoves it off, bang on bang'); c.go(after(8, skid_far(c, z, me.f, 48))); yield from surfs(me, D, 2)
            strip.say('back it comes, into the tide again'); z.stunned = 0; z.held_ = False; to(me, z, 34, 122, 2.8); yield from me.stand(26); D.n[id(z)] = 3; z.hp = 6; strip.say('and the tide burns'); yield from lit(me, D, 'b')
        def c_():
            strip.say('it lifts its foot: there is no ground'); yield from me.stand(18); to(me, z, 38, 122, 1.4); yield from me.stand(8); yield from let_go(me, D, 0); strip.say('round behind it, where it does not look'); z.way = lambda: (118, 122); strip.stick(1, -1); yield from me.go(38, -21, run=True); strip.stick(1, 1); yield from me.go(34, 20, run=True); strip.stick(); yield from me.turn('left', 1)
            z.dir = 'right'; yield from let_go(me, D, 0); strip.say('he jerks up: it stumbles before it can strike'); yield from third(me, D, 'c'); D.n[id(z)] = 3; z.hp = 8; strip.say('held: everything rises'); yield from shut(me, 'c', 2, 13); strip.say('let go: it falls burning, and three coats go up'); yield from falls(me, D, 78, 42)
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return film(c, g())
    return looped(go)
def skid_far(c, z, way, far, n=14):                 # shoved, never lifted: its feet tear the turf
    c.go(skid(c, z))
    for i in range(n): z.x += way * far * 2 * (1 - (i + .5) / n) / n; z.stunned = max(z.stunned, 6); yield
def fight(kind):
    def go(L):
        x0, S = dict(a=(46, ((102, 116), (118, 126), (138, 119), (300, 122), (300, 122, 1))), b=(100, ((140, 118), (58, 125), (160, 126), (300, 121), (300, 124, 1))), c=(46, ((82, 120), (108, 118), (8, 124), (300, 122), (300, 122, 1))))[kind]
        c, me, air, F, D = lay(L, kind, x0, 122, S); a, b, d, e, z = F; e.hidden = z.hidden = True; z.hp = 7; come(c, a, b, d, n=28)
        def a_():
            strip.say('he goes right through them'); yield from me.stand(8); strip.stick(1, 1); yield from me.go(26, 10, run=True); strip.stick(1); yield from me.go(58, run=True); strip.say('they run after him, over his cakes'); [to(me, f, dx, y, 2.2) for f, dx, y in ((a, -34, 130), (b, -50, 134), (d, -66, 128))]; strip.stick(1, -1); yield from me.go(14, -8); strip.stick(); yield from me.turn('left', 1)
            strip.say('a paw of clay'); yield from fling(me, D, 0); strip.say('one bite: his whole way burns'); yield from lit(me, D, 'a'); bring(c, e, 92, 120, 20, -1); bring(c, z, 60, 124, 34, -1); strip.say('he misses: a bare spark'); yield from teeth(me, air, back=3); c.go(smack(e, me)); yield from wait(5); me.struck(1)
            strip.say('back through them, and he stamps'); strip.stick(-1); yield from me.go(-92, -2, run=True); strip.stick(); yield from me.turn('right', 1); to(me, z, 52, 119, 1.8); to(me, e, 34, 114, 1.4); yield from third(me, D, 'a'); yield from fling(me, D, 0); [D.give(f, 3) for f in (e, z) if not f.hidden]
            strip.say('held: the field before his jaws'); yield from out(me, air, 3, 11)
        def b_():
            strip.say('they come from both sides'); yield from me.stand(12); yield from roll(me, D, 0); yield from roll(me, D, 1); strip.say('he shakes: all wear two coats, or three'); yield from third(me, D, 'b'); strip.say('one bite'); yield from lit(me, D, 'b')
            bring(c, e, 128, 119, 24); bring(c, z, 160, 126, 34); strip.say('one gets through'); yield from me.stand(16); yield from smack(e, me); me.struck(-1); e.held_ = False; strip.say('down and round: the tide goes with him'); strip.stick(0, 1); yield from me.go(0, 8, run=True); strip.stick(-1); yield from me.go(-34, run=True); strip.stick(0, -1); yield from me.go(0, -8); strip.stick(); yield from me.turn('right', 1); to(me, e, 40, 119, 2); to(me, z, 62, 125, 2)
            yield from roll(me, D, 0); D.give(z); strip.say('held: the tide is drawn in under him'); yield from shut(me, 'b', 3, 11); strip.say('let go: the surf breaks to both sides'); yield from surfs(me, D, 3, True)
        def c_():
            strip.say('the ground goes from under them'); yield from me.stand(12); yield from let_go(me, D, 0); yield from let_go(me, D, 1); strip.say('a bite: the pillars go up'); yield from bite(me, air, D, 'c'); yield from wait(2)
            bring(c, e, 92, 121, 20); bring(c, z, 126, 123, 34); strip.say('a glide between them: he drops all he drew up'); strip.stick(1); yield from me.stand(8); yield from me.glide(); strip.stick(); yield from me.turn('left', 1); strip.say('and the ground rises again'); to(me, z, -36, 124, 1.6); to(me, e, -52, 118, 1.6); yield from me.stand(4); yield from let_go(me, D, 0)
            c.go(smack(z, me)); yield from wait(6); me.struck(1); z.held_ = False; [D.give(f, 3) for f in (e, z)]; strip.stick(-1, 1); yield from me.go(-46, 9, run=True); strip.stick(); strip.say('held: everything rises, and they stumble'); c.go(after(12, once(lambda: [c.go(lets_go(c, f, D, 30)) for f in round_(me, 90, 26)]))); yield from shut(me, 'c', 3, 11); strip.say('let go: the turf itself comes down burning'); yield from falls(me, D, 84, 54, 6)
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return play_.film(c, g())
    return looped(go)
