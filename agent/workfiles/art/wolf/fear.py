# fear.py: page 2, the howl: Full Chest (voice.py a) + fearshock, a stack any weapon may give: as many as breaths let out. while one is left the foe is stiff: no step, no blow, grey as in the hush; each has its second, the top one runs out and drops, then the next
import voice
from voice import *
from pips import piles
SEC = 30
class Mob(voice.Mob):
    fear = 0; left = 0
    def __init__(s, *a, **k): super().__init__(*a, **k); s.land = {}
    def shock(s, n):
        if s.hidden: return
        s.fear = min(3, s.fear + n); s.left = SEC; s.land['fearshock'] = s.c.t
    def tick(s):
        if s.fear and s.lift <= 0 and abs(s.vx) < .5 and not s.grip:
            s.vx = s.vy = 0; s.spin = s.turn = 0; s.quiet(3) if not s.hush else setattr(s, 'hush', 3); s.left -= 1
            if s.left <= 0: s.fear -= 1; s.left = SEC
            if not s.fear: s.hush = 1
        super().tick()
    def wreck(s, *a, **k): s.fear = 0; super().wreck(*a, **k)
    def draw(s, sc):
        super().draw(sc)
        if s.fear and not s.hidden: piles(s.c, sc, s.x, s.y, s.lift + s.high * 1.9 + 5, dict(fearshock=s.fear), s.land)
def blown(c, me, n):                                 # as it was: one breath shoves, two trip, three throw. none is broken by it now: they come down stiff
    N = [0]
    def on(f, a):
        w = math.cos(math.radians(a)); i = N[0]; N[0] += 1; f.shock(n)
        if f.big: f.hit(w * (1.5 + n), 0, 0, 6); plates(c, f, w, n); return
        far = max(14, min(158, me.x + w * ((46, 52, 54)[n - 1] + 22 * i))); f.hit(max(-4.5, min(4.5, (far - f.x) / (9, 13, 21)[n - 1])), (-.35, .35, 0, -.2)[i % 4], (0, 1.2, 2.6, 4)[n], 12, w * (0, 0, 14, 22)[n], size=.6)
    return on
voice.Mob, voice.blown = Mob, blown
def stage_(l, seed=5): return voice.stage_(l, seed)
def stiff(l):                                        # the rule alone: in, out, and what he does with the time
    c, me = stage_(l); A = Mob(c, 92, 66).nears(me); B = Mob(c, 128, 60).nears(me, 46, dy=-6); C = Mob(c, 152, 73).nears(me, 62, dy=7) if l > 1 else None
    def s():
        keys.say(('a hit is a breath', 'two hits, two breaths', 'three hits, three breaths')[l - 1]); yield from me.stand(6); yield from go_near(c, me)
        for i in range(l): keys.tap('light'); yield from (snap if i % 2 == 0 else rake)(c, me, vx=.7, slow=4); take(c, me)
        yield from me.settle(3); keys.tap('heavy'); keys.say(('heavy: one breath, one fearshock on each', 'heavy: two breaths, two fearshocks on each', 'heavy: three breaths, three fearshocks')[l - 1]); yield from rear(c, me, 7); yield from blast(c, me, l, blown(c, me, l), stay=8); yield from me.settle(4); keys.say('stiff with fear: it can not move or strike')
        yield from go_near(c, me, 30, 3.4, 40, True); keys.tap('light'); yield from rake(c, me, vx=0, cut=30); keys.tap('light'); yield from snap(c, me, vx=0); T = sorted((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - me.x)); T[0].wreck(2, 10, me.f); c.jolt = 4; yield from me.settle(5); keys.say('each lasts a second, then one is gone')
        for _ in range(SEC * l + 20):
            if not any(f.fear for f in c.foes if not f.hidden): break
            me.p = me.rest; me.calm = True; yield
        keys.say('none left: it moves again'); [f.__dict__.update(way=(me.x + 30, f.y), speed=.8) for f in c.foes if not f.hidden]; yield from me.stand(16); leave(c); yield from home(c, me)
    return film(c, s())
def film(c, g):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=380); c.sc._close(); return c.sc.frames[:end[0] if end else 380]
voice.film = film
def fight(l):
    c, me = stage_(l, seed=7); A = Mob(c, 112, 66).nears(me, 28, .7); B = Mob(c, -6, 70, dir='right').nears(me, 34, .8, 3); G = Mob(c, 184, 64, True).nears(me, 58, .8)
    def s():
        yield from me.stand(4); keys.say('bites fill his chest'); yield from me.go(20, 0, run=True); yield from go_near(c, me, 32); keys.tap('light'); yield from snap(c, me, vx=.7); take(c, me); keys.tap('light'); yield from rake(c, me, vx=.7); take(c, me); keys.stick(-1); yield from aim(c, me, 'left'); keys.stick(); yield from go_near(c, me, 32, most=16); keys.tap('light'); yield from snap(c, me, vx=.6); take(c, me)
        me.dir = 'right'; keys.tap('heavy'); keys.say('three breaths: both sides stiff with fear'); yield from rear(c, me, 7); yield from blast(c, me, 3, blown(c, me, 3), behind=blown(c, me, 3)); yield from me.settle(3)
        keys.say('time for the big one'); yield from me.go(max(0, G.x - me.x - 32), G.y - me.y, 5, True) if G.x - me.x > 34 else wait(1); me.dir = 'right'
        for g in (lambda: rake(c, me, vx=0, cut=30), lambda: rake(c, me, True, vx=0, cut=-30), lambda: snap(c, me, vx=0)): keys.tap('light'); yield from g()
        G.wreck(2.4, 14, 1.4); c.jolt = 6; yield from me.settle(4); E = Mob(c, 196, 72); E.way = (150, 70); E.speed = 2; F = Mob(c, 210, 60); F.way = (160, 60); F.speed = 2; keys.stick(-1); yield from me.dash(-min(52, me.x - 34)); keys.stick(); me.dir = 'right'
        keys.say('heavy held: the long howl'); yield from press_(me, 3, 5); keys.let('heavy'); keys.stick(1, 1); yield from long_howl(c, me, 34, 14, .4); keys.stick(); keys.say('its last bark: stiff, all of them'); yield from me.play(Key(FILL, 4, 0, 'both')); yield from blast(c, me, 3, blown(c, me, 3), stay=6); yield from me.settle(4); yield from wait(24); leave(c); yield from home(c, me)
    return film(c, s())
SCENES = dict(stiff=stiff, light=voice.a_light, heavy=voice.a_heavy, fight=fight); LEVELS = dict(fight=(3,))
